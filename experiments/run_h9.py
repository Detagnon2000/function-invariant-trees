"""H9 learners (preregistration/phase3c_prereg.md §B). Same folds/seeds/training as the scaled study; each trained model is
evaluated on the ORIGINAL test forests and on each restructuring pipeline's test forests. Resumable. Output results/h9_within.jsonl."""
import argparse, json, os, pickle, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np
import data
import run_scaled as rs

PIPES = ["R1_prune", "R2_merge", "R3_bornagain"]
MODELS = ["M1", "M1h", "M4", "M5", "M2a"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--datasets", default=",".join(data.REAL)); ap.add_argument("--seeds", default="0,1,2,3,4")
    ap.add_argument("--folds", default="0,1,2,3,4"); a = ap.parse_args()
    out = os.path.join(rs.HERE, "results", "h9_within.jsonl")
    done = set()
    if os.path.exists(out):
        for l in open(out):
            try:
                r = json.loads(l); done.add((r["dataset"], r["model"], r["fold"], r["seed"]))
            except json.JSONDecodeError:
                pass
    for ds in a.datasets.split(","):
        RS_ = pickle.load(open(os.path.join(rs.HERE, "restructure", f"{ds}.pkl"), "rb"))
        ex, tg = RS_["forests"], RS_["targets"]
        bd = None
        for model in MODELS:
            names = rs.ROWS_OF.get(model, [model])
            for k in [int(x) for x in a.folds.split(",")]:
                for seed in [int(x) for x in a.seeds.split(",")]:
                    if all((ds, n, k, seed) in done for n in names):
                        continue
                    bd = bd or rs.Bundle(ds)
                    ids = None

                    def hook(name, pred_fn, featurize, f):
                        te = f["te"]; yte = bd.y[te]
                        res = {}
                        for E in PIPES:
                            ids = [bd.meta[i]["id"] for i in te]
                            p = pred_fn([featurize(ex[E][j]) for j in ids])
                            res[f"mae_{E}"] = rs.mae(p, np.array([tg[E][j] for j in ids]))   # primary: own accuracy
                            res[f"mae_{E}_origtgt"] = rs.mae(p, yte)                         # secondary: original accuracy
                        return res
                    t0 = time.time()
                    rows = rs.run_fold_seed(bd, k, seed, model, "h9", hook=hook, do_shift=False)
                    for n, r in rows.items():
                        r.update(task="h9", dataset=ds, model=n, fold=k, seed=seed, wall_s=time.time() - t0)
                        with open(out, "a") as fh:
                            fh.write(json.dumps(r) + "\n")
                        print(f"h9 {ds} {n} f={k} s={seed} mae={r['mae']:.4f} " +
                              " ".join(f"{E[:2]}={r['mae_' + E] - r['mae']:+.1e}" for E in PIPES) + f" wall={r['wall_s']:.0f}s", flush=True)


if __name__ == "__main__":
    main()
