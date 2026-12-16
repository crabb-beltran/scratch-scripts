#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.11: filtro (WHERE) y expresiones (AS) desde la consulta DL 2.0 vigente, dominio nuevo agregado a
dbt_project.yml, consulta vigente de la prueba de conexión y aviso cuando la lista maestra sobrescribe dominio/subdominio.
Todo ficticio. Uso: python3 tests/test_v611.py   (desde /home/claude/pub)."""
import contextlib, importlib.util, io, subprocess, sys, tempfile
from collections import defaultdict
from pathlib import Path

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
spec68 = importlib.util.spec_from_file_location("t68", GEN / "tests/test_v68.py")
t68 = importlib.util.module_from_spec(spec68)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec68.loader.exec_module(t68)      # reutiliza montar/fila de v6.8 (el módulo termina con sys.exit)
    except SystemExit:
        pass
g = t68.g
RES = []


def check(n, c, d=""):
    RES.append(bool(c))
    print(("PASS" if c else "FAIL"), n, "" if c else f"-> {d}")


check("V0 VERSION 6.11.1", g.VERSION == "6.11.1")

# ------------------------------------------------------------------ partes_sql
Q = """SELECT
    A_MES,
    B,
    TO_CHAR(LAST_DAY(TO_DATE(A_MES,'YYYYMM')),'YYYY-MM-DD') AS PERIODO_X,
    TO_CHAR(SYSDATE,'YYYY-MM-DD') AS CARGA_X
  FROM {ZZZ_OWNER_DB}.T_UNO
  WHERE A_MES =  TO_NUMBER(TO_CHAR(ADD_MONTHS(SYSDATE, -1),'YYYYMM'))
  ORDER BY B
"""
p = g.partes_sql(Q)
ex = {g.col_alias(x)[0].upper(): g.col_alias(x)[1] for x in g.split_cols(p["select"]) if g.col_alias(x)[1]}
check("S1 expresiones AS", ex == {"PERIODO_X": "TO_CHAR(LAST_DAY(TO_DATE(A_MES,'YYYYMM')),'YYYY-MM-DD')",
                                  "CARGA_X": "TO_CHAR(SYSDATE,'YYYY-MM-DD')"}, ex)
check("S2 WHERE de nivel 0 sin ORDER BY", p["where"] == "A_MES = TO_NUMBER(TO_CHAR(ADD_MONTHS(SYSDATE, -1),'YYYYMM'))", p["where"])
p2 = g.partes_sql("SELECT A FROM X WHERE B IN (SELECT C FROM Y WHERE D = 'WHERE') AND E = 1")
check("S3 subconsulta y literal no cortan", p2["where"] == "B IN (SELECT C FROM Y WHERE D = 'WHERE') AND E = 1", p2["where"])
check("S4 sin WHERE", g.partes_sql("SELECT A FROM X")["where"] == "")

# ------------------------------------------------------------------ consulta_dl2: rama de trabajo y origin/<dev> sin checkout
YML = "extractor:\n  env:\n    - key: source.query_string\n      value: |\n" + "".join(f"        {l}\n" for l in Q.splitlines())
with tempfile.TemporaryDirectory() as tmp:
    art = Path(tmp) / "art"
    rel = "co/data_source/zzz/t_uno/zzz_t_uno.yaml"
    (art / rel).parent.mkdir(parents=True)
    (art / rel).write_text(YML, encoding="utf-8")
    q, o = g.consulta_dl2(art, "zzz", "t_uno")
    check("D1 rama de trabajo", o == "rama de trabajo" and "WHERE A_MES" in q, o)
    run = lambda *c: subprocess.run(["git", "-C", str(art), *c], capture_output=True, check=True)
    run("init", "-q"); run("config", "user.email", "t@t"); run("config", "user.name", "t")
    run("add", "-A"); run("commit", "-qm", "x")
    run("update-ref", f"refs/remotes/origin/{g.ENV_DEV}", "HEAD")
    (art / rel).unlink()
    q, o = g.consulta_dl2(art, "zzz", "t_uno")
    check("D2 sin archivo en la rama: origin/<rama dev>", o == f"origin/{g.ENV_DEV}" and "PERIODO_X" in q, o)
    check("D3 no hace checkout (el archivo sigue sin existir)", not (art / rel).exists())
    check("D4 sin ingesta en ningún lado", g.consulta_dl2(art, "zzz", "otra") == ("", ""))

# ------------------------------------------------------------------ render: filtro en la consulta
for est, conector in (("snapshot", "WHERE"), ("incremental", "AND")):
    with tempfile.TemporaryDirectory() as tmp:
        a = t68.montar(tmp)
        kw = dict(filtro="A_MES = 202611")
        if est == "incremental":
            kw.update(columna_control="COL1", ventana_dias="3")
        res, out, _ = t68.correr(tmp, a, [t68.fila("zzz", "t1", estrategia=est, llave="COL1", **kw)])
        y = t68.yaml_t(out, "zzz", "t1")
        check(f"F1 {est}: WHERE del filtro", "WHERE A_MES = 202611" in y, y[y.find("SELECT"):][:300])
        if est == "incremental":
            check("F2 incremental: la ventana va con AND", "AND COL1 >=" in y, y[y.find("SELECT"):][:400])
with tempfile.TemporaryDirectory() as tmp:
    a = t68.montar(tmp)
    res, out, _ = t68.correr(tmp, a, [t68.fila("zzz", "t1", estrategia="snapshot", llave="COL1")])
    check("F3 sin filtro no hay WHERE", "WHERE" not in t68.yaml_t(out, "zzz", "t1"))
    tf = g.read_csv(g.rutas("zzz")["tablas"])
    check("F4 columna filtro en tablas.csv", "filtro" in tf[0], list(tf[0])[:20])

# ------------------------------------------------------------------ dominio nuevo -> dbt_project.yml
DBTP = """name: acme_dbt
vars:
  # Dataset STD
  STD_CUST: std_cust
  PT_X: 'x'

models:
  acme_dbt:
    std_cust:
      +schema: 'std_cust'
      +materialized: incremental
      +persist_docs:
        relation: true
        columns: true
    prd_cli:
      +schema: 'prd_cli'
"""
txt, notas = g.agregar_dominios_dbt(DBTP, ["pagos"])
L = txt.splitlines()
i = next(k for k, l in enumerate(L) if l.strip().startswith("std_pagos:"))
check("M1 bloque std_pagos copiado de std_cust", L[i + 1].strip() == "+schema: 'std_pagos'" and "columns: true" in L[i + 5], L[i:i + 6])
check("M2 marca dl2-gen en la primera línea", g.MARCA_VAR in L[i], L[i])
check("M3 queda antes de prd_cli y no toca lo demás",
      L.index("    prd_cli:") == i + 6 and g.es_subsecuencia(DBTP.splitlines(), L), L[i:i + 8])
check("M4 idempotente", g.agregar_dominios_dbt(txt, ["pagos"])[0] == txt)
check("M5 yaml válido", g.yaml.safe_load(txt)["models"]["acme_dbt"]["std_pagos"]["+schema"] == "std_pagos")
with tempfile.TemporaryDirectory() as tmp:
    a = t68.montar(tmp)
    (Path(a.models) / "dbt_project.yml").write_text(DBTP, encoding="utf-8")
    o = Path(tmp) / "o"
    with contextlib.redirect_stdout(io.StringIO()):
        g.escribir_dbt_vars(a, o, {}, "ZZZ", None, dominios=["pagos"])
    t = (o / "models/dbt_project.yml").read_text(encoding="utf-8")
    check("M6 escribir_dbt_vars: bloque y var STD_PAGOS", "std_pagos:" in t and "STD_PAGOS: 'std_pagos'" in t, t)
check("M7 dominio oficial sin declarar ya no bloquea", "(coordinar con TL)" not in (GEN / "gen_ingestas.py").read_text(encoding="utf-8"))

# ------------------------------------------------------------------ prueba de conexión vigente
t = t68.fila("zzz", "t1")
_, consulta, columnas, aviso = g.yaml_prueba({"extractor": {"env": [{"key": "source.query_string", "value": "x"}]}}, t, "0 5 * * *")
check("P1 consulta vigente con el owner de la tabla base", "WHERE t.owner IN ('{ZZZ_OWNER_DB}')" in consulta
      and "days_without_analyzing" in consulta and "consult_date" in consulta, consulta)
check("P2 columnas (cipher) = alias de la consulta", columnas.split(",") ==
      ["owner", "table_name", "num_rows", "blocks", "avg_row_len", "size_mb_aprox", "last_analyzed",
       "days_without_analyzing", "partitioned", "temporary", "consult_date"], columnas)
check("P3 sin aviso con owner", not aviso, aviso)

# ------------------------------------------------------------------ aviso de la lista maestra
with tempfile.TemporaryDirectory() as tmp:
    g.OUT = Path(tmp) / "out"
    R = g.rutas("zzz")
    R["in"].mkdir(parents=True)
    f0 = t68.fila("zzz", "t1", dominio="Pagos Corregido", subdominio="sub")
    g.escribir_tablas(R["tablas"], [f0])
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        g.preparar_sistema("zzz", [{"tabla_origen": f0["tabla_origen"], "sistema_origen": "zzz", "dominio": "Pasivos",
                                    "subdominio": "sub"}])
    check("L1 aviso en consola cuando la lista sobrescribe el dominio", "AVISO lista maestra" in buf.getvalue()
          and "Pagos Corregido" in buf.getvalue() and "subdominio" not in buf.getvalue(), buf.getvalue())
    check("L2 manda la lista", g.read_csv(R["tablas"])[0]["dominio"] == "Pasivos")
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        g.preparar_sistema("zzz", [{"tabla_origen": f0["tabla_origen"], "sistema_origen": "zzz", "dominio": "Pasivos",
                                    "subdominio": "sub"}])
    check("L3 sin diferencia no hay aviso", "AVISO" not in buf.getvalue() and g.AVISOS_LISTA["zzz"] == [], buf.getvalue())

# ------------------------------------------------------------------ renombres solo del sistema en proceso (v6.11.1)
g.SISTEMA_NOMBRE.clear(); g.SISTEMA_NOMBRE.update({"viejo": "nuevo", "zzz": "zzz"})
g.SIS_ACTUAL[:] = ["zzz"]
check("N1 procesando otro sistema no se renombra", g.renombrar("VIEJO_DATASET_RAW") == "VIEJO_DATASET_RAW" and g._cambian() == {})
g.SIS_ACTUAL[:] = ["viejo"]
check("N2 procesando el sistema renombrado sí", g.renombrar("VIEJO_DATASET_RAW") == "NUEVO_DATASET_RAW")
g.SIS_ACTUAL[:] = []; g.SISTEMA_NOMBRE.clear()

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
sys.exit(0 if all(RES) else 1)
