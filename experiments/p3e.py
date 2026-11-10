"""Post-hoc capacity-matched comparison (notes/phase3e_posthoc_plan.md). Resumable. Output results/p3e_runs.jsonl.
  python p3e.py m1j32 --datasets a,b    M1 with J = 32 measures (H9 code path; evaluated on original + R3 distilled)
  python p3e.py m2l16 --datasets a,b    M2L with P = 16 probes (Phase 3d code path, s_rel from the Phase 3d pilot)"""
import argparse, json, os, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np
import data, run_scaled as rs, p3d

OUT = os.path.join(rs.HERE, "results", "p3e_runs.jsonl")


def m1j32(datasets, seeds=range(5), folds=range(5)):
    done = p3d.done_keys(OUT, ("dataset", "model", "fold", "seed"))
    for ds in datasets:
        ex, tg = p3d.load_r3(ds); bd = None
        for k in folds:
            for seed in seeds:
                if all((ds, n, k, seed) in done for n in ("M1J32-MLP", "M1J32-GB")):
                    continue
                bd = bd or rs.Bundle(ds)

                def hook(name, pred_fn, featurize, f):
                    ids = [bd.meta[i]["id"] for i in f["te"]]
                    p = pred_fn([featurize(ex[j]) for j in ids])
                    return dict(mae_R3=rs.mae(p, np.array([tg[j] for j in ids])), mae_R3_origtgt=rs.mae(p, bd.y[f["te"]]))
                t0 = time.time(); rs.J = 32
                try:
                    rows = rs.run_fold_seed(bd, k, seed, "M1", "p3e", hook=hook, do_shift=False)
                finally:
                    rs.J = 16
                for n, r in rows.items():
                    r.update(task="p3e", dataset=ds, model=n.replace("M1", "M1J32"), fold=k, seed=seed, J=32, wall_s=time.time() - t0)
                    p3d.append(OUT, r)
                print(f"m1j32 {ds} f={k} s={seed} mae={rows['M1-MLP']['mae']:.4f} wall={time.time() - t0:.0f}s", flush=True)


def m2l16(datasets, seeds=range(5), folds=range(5)):
    s_rel = p3d.chosen_s_rel()
    done = p3d.done_keys(OUT, ("dataset", "model", "fold", "seed"))
    for ds in datasets:
        ex, tg = p3d.load_r3(ds); bd = None
        for k in folds:
            for seed in seeds:
                if all((ds, n, k, seed) in done for n in ("M2L16-MLP", "M2L16-GB")):
                    continue
                bd = bd or rs.Bundle(ds); t0 = time.time()
                rows = p3d.m2l_run(bd, k, seed, ex, tg, s_rel, P=16)
                for n, r in rows.items():
                    r.update(task="p3e", dataset=ds, model=n.replace("M2L", "M2L16"), fold=k, seed=seed, P=16, wall_s=time.time() - t0)
                    p3d.append(OUT, r)
                print(f"m2l16 {ds} f={k} s={seed} mae={rows['M2L-MLP']['mae']:.4f} wall={time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("stage"); ap.add_argument("--datasets", default=",".join(data.REAL))
    a = ap.parse_args(); {"m1j32": m1j32, "m2l16": m2l16}[a.stage](a.datasets.split(","))
