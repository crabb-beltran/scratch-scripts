#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.12.3 (G30): la decisión del equipo sobre una sugerencia ambigua del catálogo se conserva
entre corridas, aunque coincida con la sugerencia. Todo ficticio. Uso: python3 tests/test_v6122.py (desde /home/claude/pub)."""
import contextlib, csv, importlib.util, io, json, sys, tempfile
from pathlib import Path
from types import SimpleNamespace

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("t610", GEN / "tests/test_v610.py")
t610 = importlib.util.module_from_spec(spec)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec.loader.exec_module(t610)
    except SystemExit:
        pass
g = t610.g
RES = []


def check(n, c, d=""):
    RES.append(bool(c))
    print(("PASS" if c else "FAIL"), n, "" if c else f"-> {d}")


def fixture(tmp, cols):
    T = Path(tmp)
    (T / "art/co").mkdir(parents=True)
    (T / "art/co/variables.yaml").write_text("environments:\n- env-dev:\n    X: '1'\n- env-prd:\n    X: '1'\n")
    (T / "mod").mkdir()
    rel = T / "ing/oracle/ods/usr_stg_sql/stg_sql_zzz"
    rel.mkdir(parents=True)
    (rel / "cookiecutter.json").write_text(json.dumps({"table_name": "USR_STG_SQL.STG_SQL_ZZZ",
                                                        "src": {"cols": ", ".join(cols), "query": "SELECT 1 FROM x.y"}}))
    _, catp = t610.catalogo(T)
    ind = T / "out/zzz/in"
    ind.mkdir(parents=True)
    tp = ind / "zzz_tablas.csv"
    with open(tp, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["tabla_origen", "sistema_origen", "dominio", "subdominio"])
        w.writerow(["ZZZ.stg_sql_zzz", "ZZZ", "x", "y"])
    a = SimpleNamespace(repos=None, artifacts=str(T / "art"), models=str(T / "mod"), ingdfw=str(T / "ing"), tablas_pos=str(tp),
                        tablas=None, catalogo=str(catp), adoptar=False)
    return a, ind


def cols(ind):
    return {c["columna"]: c for c in g.read_csv(ind / "zzz_columnas.csv")}


def editar(ind, cambios):
    filas = list(cols(ind).values())
    for f in filas:
        f.update(cambios.get(f["columna"], {}))
    g.write_csv(ind / "zzz_columnas.csv", filas, g.COLUMNAS)


check("V0 VERSION 6.12.x", g.VERSION.startswith("6.12"))
with tempfile.TemporaryDirectory() as tmp:
    a, ind = fixture(tmp, ["P_CUENTA", "CUENTA_FECHA", "FECHA_CUENTA", "CUENTA_FECHA_X"])
    t610.scan(a)
    c = cols(ind)
    amb = [k for k, v in c.items() if "ambiguo" in v["motivo"]]
    check("H1 ambiguas quedan pendiente sin tag", amb and all(c[k]["estado_gobierno"] == "pendiente" and c[k]["policy_tag"] == g.PEND for k in amb),
          {k: (v["policy_tag"], v["estado_gobierno"], v["motivo"]) for k, v in c.items()})
    k1 = amb[0]
    sug = c[k1]["tag_sugerido"]
    otro = next(t for t in ("PT_SC_DATE", "PT_SC_ACCOUNT_NUMBERS") if t != sug)
    k2 = amb[1] if len(amb) > 1 else None
    k3 = amb[2] if len(amb) > 2 else None
    cambios = {k1: {"policy_tag": sug, "estado_gobierno": "dev", "observaciones": "revisado por DE"}}
    if k2:
        cambios[k2] = {"policy_tag": otro, "estado_gobierno": "dev", "observaciones": "revisado por DE"}
    if k3:   # igual a la sugerencia pero sin rastro humano: el script lo trata como suyo
        cambios[k3] = {"policy_tag": c[k3]["tag_sugerido"], "estado_gobierno": "dev"}
    editar(ind, cambios)
    t610.scan(a)
    c2 = cols(ind)
    check("H2 decisión igual a la sugerencia se conserva (dev)", c2[k1]["policy_tag"] == sug and c2[k1]["estado_gobierno"] == "dev", c2[k1])
    check("H3 la fila no vuelve a escalar", "ambiguo" not in c2[k1]["motivo"] and "escalar" not in c2[k1]["motivo"], c2[k1]["motivo"])
    if k2:
        check("H4 decisión distinta a la sugerencia se conserva (dev)", c2[k2]["policy_tag"] == otro and c2[k2]["estado_gobierno"] == "dev", c2[k2])
    if k3:
        check("H5 sin responsable/ticket/observaciones se recalcula (pendiente)",
              c2[k3]["policy_tag"] == g.PEND and c2[k3]["estado_gobierno"] == "pendiente", c2[k3])
    check("H6 P_CUENTA (no ambigua) sin cambios", c2["P_CUENTA"]["policy_tag"] == c["P_CUENTA"]["policy_tag"])
    t610.scan(a)
    check("H7 idempotente", cols(ind) == c2)
    editar(ind, {k1: {"policy_tag": "PT_XX_NO_EXISTE"}})
    t610.scan(a)
    check("H8 tag fuera del catálogo no cuenta como decisión", cols(ind)[k1]["estado_gobierno"] == "pendiente", cols(ind)[k1])

# ------------------------------------------------------------------ G31 --solo-prd
from collections import defaultdict
spec68 = importlib.util.spec_from_file_location("t68", GEN / "tests/test_v68.py")
t68 = importlib.util.module_from_spec(spec68)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec68.loader.exec_module(t68)
    except SystemExit:
        pass
check("V1 VERSION 6.12.3", t68.g.VERSION == "6.12.3")
for solo in (False, True):
    with tempfile.TemporaryDirectory() as tmp:
        a = t68.montar(tmp)
        a.solo_prd = solo
        (Path(tmp) / "acme-models/acme_dbt/models/std_cust/__sources.yml").write_text(
            "version: 2\n\nsources:\n  - name: 'raw_zzz'\n    schema: \"{{ var('ZZZ_DATASET_RAW') }}\"\n    tables:\n      - name: 'otra'\n",
            encoding="utf-8")
        t68.g.OUT = Path(tmp) / "out"
        R = t68.g.rutas("zzz")
        R["in"].mkdir(parents=True, exist_ok=True)
        R["out"].mkdir(parents=True, exist_ok=True)
        t68.g.escribir_tablas(R["tablas"], [t68.fila("zzz", "tprd", llave="COL1"), t68.fila("zzz", "tdev", llave="COL1")])
        t68.g.write_csv(R["columnas"], [{"tabla": f"zzz_{t}", "orden": "1", "columna": "COL1", "origen": "ddl", "incluir": "sí",
                                         "tipo_std": "STRING", "descripcion": "d", "policy_tag": "PT_IU_OTHERS",
                                         "estado_gobierno": e} for t, e in (("tprd", "aprobado"), ("tdev", "dev"))], t68.g.COLUMNAS)
        with contextlib.redirect_stdout(io.StringIO()):
            res = t68.g.paso_render(a, "zzz", defaultdict(dict), {})
        r = {x["tabla"]: x for x in res}
        fuera = lambda k: any("fuera de --solo-prd" in p_ for p_ in r[k]["pend"])
        srcs = " ".join(f.read_text(encoding="utf-8") for f in (R["out"] / "models").rglob("__sources.yml"))
        cp = (R["out"] / "copiar_a_repos.sh").read_text(encoding="utf-8")
        if solo:
            check("S1 --solo-prd: la tabla sin aval queda fuera", fuera("zzz_tdev") and r["zzz_tdev"]["estado"] == "BORRADOR", r["zzz_tdev"]["pend"])
            check("S2 --solo-prd: la tabla con aval no se marca", not fuera("zzz_tprd"), r["zzz_tprd"]["pend"])
            check("S3 --solo-prd: __sources.yml sin la tabla sin aval", "tdev" not in srcs and "tprd" in srcs, srcs)
            check("S4 --solo-prd: copiar_a_repos.sh no copia la tabla sin aval", "zzz_tdev" not in cp, cp)
        else:
            check("S5 sin --solo-prd: nada queda fuera", not fuera("zzz_tdev") and not fuera("zzz_tprd"))
            check("S6 sin --solo-prd: __sources.yml con ambas", "tdev" in srcs and "tprd" in srcs, srcs)
src = (GEN / "flujo_ingesta.sh") if (GEN / "flujo_ingesta.sh").exists() else (GEN / "flujo/flujo_ingesta.sh")
check("S7 flujo pasa GEN_OPTS al generador", src.read_text(encoding="utf-8").count('gen_ingestas.py "$SIS" $GEN_OPTS') == 2)

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
sys.exit(0 if all(RES) else 1)
