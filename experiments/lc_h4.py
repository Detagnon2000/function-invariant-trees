"""H4″ learning curve (preregistration/phase3c_prereg.md §A). Resumable; worker k of W runs tasks with index % W == k.
Usage: python lc_h4.py --worker k --workers W     → results/lc_h4.jsonl
"""
import argparse, json, os, pickle, time
os.environ.setdefault("FOREST_ZOO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "zoo_scaled"))
import numpy as np, torch
import data, zoo, forests as fo, models as mo
import run_scaled as rs

HERE = rs.HERE
POOL = os.path.join(HERE, "lc_pool")
SIZES = [120, 250, 500, 1000, 2000]; SEEDS = [0, 1, 2, 3, 4]; LAWS = ["syn_gmm5", "syn_checker2"]
N_POOL, N_TEST, N_VAL = 3000, 500, 200


def pool(law):
    path = os.path.join(POOL, f"{law}.pkl")
    if os.path.exists(path):
        return pickle.load(open(path, "rb"))
    os.makedirs(POOL, exist_ok=True)
    Xp, yp, Xt, yt = data.split(law)
    rng = np.random.default_rng([4242, LAWS.index(law)])
    F, y = [], []
    for i in range(N_POOL):
        c = zoo.sample_config(rng, i, synth=True); c["synth"] = law
        arrs, meta = zoo.train_forest(c, Xp, yp, Xt, yt)
        F.append([dict(left=arrs["t0_left"], right=arrs["t0_right"], feat=arrs["t0_feat"], thr=arrs["t0_thr"], val=arrs["t0_val"])])
        y.append(meta["test_acc"])
    P = dict(F=F, y=np.array(y)); pickle.dump(P, open(path + ".tmp", "wb")); os.replace(path + ".tmp", path)
    return P


def run(law, n, seed):
    P = pool(law); d = 5 if law == "syn_gmm5" else 2
    F, y = P["F"], P["y"]
    te = np.arange(N_TEST); va = np.arange(N_TEST, N_TEST + N_VAL); trpool = np.arange(N_TEST + N_VAL, N_POOL)
    tr = np.random.default_rng([seed, n, LAWS.index(law)]).choice(trpool, n, replace=False)
    X = {i: mo.leaf_feats(F[i], d, hard=True) for i in np.r_[tr, va, te]}
    thr = fo.threshold_pool([F[i] for i in tr], d); q = (np.arange(rs.M) + .5) / rs.M
    loc = np.stack([np.quantile(p, q) for p in thr]); iqr = np.array([max(np.subtract(*np.percentile(p, [75, 25])), 1e-3) for p in thr])
    torch.manual_seed(seed)
    net = mo.M1(rs.J, d, rs.M, rs.K, loc, iqr / rs.M)
    t0 = time.time()
    pred, ep, vbest = rs.train_torch(net, mo.collate_leaves, [X[i] for i in tr], y[tr], [X[i] for i in va], y[va], seed, rs.PAIR_BUDGET)
    r2 = lambda p, t: float(1 - np.sum((p - t) ** 2) / np.sum((t - t.mean()) ** 2))
    p_mlp = pred([X[i] for i in te])
    net.eval()

    def zf(items):
        with torch.no_grad():
            return np.concatenate([net.embed(mo.collate_leaves([items[j] for j in bi])).numpy()
                                   for bi in rs.batches(range(len(items)), items, rs.PAIR_BUDGET)])
    gb = rs.fit_gb(list(zf([X[i] for i in tr])), y[tr], seed)
    p_gb = gb.predict(zf([X[i] for i in te])); v_gb = rs.mae(gb.predict(zf([X[i] for i in va])), y[va])
    star = "MLP" if vbest <= v_gb else "GB"
    return dict(law=law, n=n, seed=seed, r2_mlp=r2(p_mlp, y[te]), r2_gb=r2(p_gb, y[te]),
                r2_star=r2(p_mlp, y[te]) if star == "MLP" else r2(p_gb, y[te]), star=star,
                val_mae_mlp=float(vbest), val_mae_gb=float(v_gb), epochs=ep, wall_s=time.time() - t0)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--worker", type=int, default=0); ap.add_argument("--workers", type=int, default=1)
    ap.add_argument("--only-pool", action="store_true"); a = ap.parse_args()
    if a.only_pool:
        for law in LAWS:
            pool(law)
        return
    out = os.path.join(HERE, "results", "lc_h4.jsonl")
    done = set()
    if os.path.exists(out):
        for l in open(out):
            try:
                r = json.loads(l); done.add((r["law"], r["n"], r["seed"]))
            except json.JSONDecodeError:
                pass
    tasks = [(law, n, s) for n in sorted(SIZES, reverse=True) for law in LAWS for s in SEEDS]  # big first: balance
    for idx, (law, n, s) in enumerate(tasks):
        if idx % a.workers != a.worker or (law, n, s) in done:
            continue
        r = run(law, n, s)
        with open(out, "a") as fh:
            fh.write(json.dumps(r) + "\n")
        print(f"lc {law} n={n} s={s} R2*={r['r2_star']:.3f} (mlp {r['r2_mlp']:.3f}, gb {r['r2_gb']:.3f}) wall={r['wall_s']:.0f}s", flush=True)


if __name__ == "__main__":
    main()
