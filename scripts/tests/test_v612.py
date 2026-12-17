#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.12: regex JDBC anclado (G27), source nuevo con la var del sistema (G25), fusión de
__sources.yml para la rama dev (G26/G28), protección de la ingesta desplegada, respaldo de ediciones en in/ y aviso de
filas repetidas en el archivo de Gobierno. Todo ficticio. Uso: python3 tests/test_v612.py   (desde /home/claude/pub)."""
import contextlib, csv, importlib.util, io, re, subprocess, sys, tempfile
from pathlib import Path
from types import SimpleNamespace

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
spec68 = importlib.util.spec_from_file_location("t68", GEN / "tests/test_v68.py")
t68 = importlib.util.module_from_spec(spec68)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec68.loader.exec_module(t68)
    except SystemExit:
        pass
g = t68.g
RES = []


def check(n, c, d=""):
    RES.append(bool(c))
    print(("PASS" if c else "FAIL"), n, "" if c else f"-> {d}")


def git(repo, *a):
    subprocess.run(["git", "-C", str(repo), *a], capture_output=True, check=True)


def repo_git(path):
    git(path, "init", "-q"); git(path, "config", "user.email", "t@t"); git(path, "config", "user.name", "t")


check("V0 VERSION 6.12.x", g.VERSION.startswith("6.12"))

# ------------------------------------------------------------------ G27 regex JDBC anclado
with tempfile.TemporaryDirectory() as tmp:
    a = t68.montar(tmp)
    res, out, _ = t68.correr(tmp, a, [t68.fila("zzz", "tab"), t68.fila("zzz", "tab_cte")])
    rx = g.load_refyaml(t68.yaml_t(out, "zzz", "tab"))["gcp"]["gcs"]["ln"]["regex"]
    m = lambda n: re.fullmatch(rx, n) is not None
    check("R1 regex anclado", rx == ".*_zzz_tab_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\\.csv$", rx)
    check("R2 coincide con y sin prefijo de país", m("2026-12-16_co_zzz_tab_2026-12-15.csv") and m("2026-12-16_zzz_tab_2026-12-15.csv"))
    check("R3 no captura la tabla con sufijo", not m("2026-12-16_co_zzz_tab_cte_2026-12-15.csv"))
    check("R4 sin llaves {n} (el deployer aplica format)", "{" not in rx)

# ------------------------------------------------------------------ G25 source nuevo con la var del sistema
PLANT = """version: 2

sources:
  - name: 'raw_flex'
    schema: "{{ var('FCC_RAW_DATASET') }}"
    description: Dataset donde se encuentran las tablas rescatadas de FLEX.
    tables:
      - name: 'a'
"""
txt, nota = g.fusionar_fuentes(PLANT, "zzz", ["t1"], esquema=("\"{{ var('ZZZ_DATASET_RAW') }}\"", "Dataset ZZZ."))
d = g.yaml.safe_load(txt)
src = next(x for x in d["sources"] if x["name"] == "raw_zzz")
check("F1 schema con la var del sistema", src["schema"] == "{{ var('ZZZ_DATASET_RAW') }}", src)
check("F2 descripción del sistema", src["description"] == "Dataset ZZZ.", src)
check("F3 el bloque copiado queda intacto", d["sources"][0]["schema"] == "{{ var('FCC_RAW_DATASET') }}")
with tempfile.TemporaryDirectory() as tmp:
    a = t68.montar(tmp)
    (Path(a.models) / "dbt_project.yml").write_text("name: acme_dbt\nvars:\n  BUC_DATASET_RAW: raw_buc\n  SAT_DATASET_RAW: raw_sat\n"
                                                     "  FCC_RAW_DATASET: raw_flex\n", encoding="utf-8")
    check("F4 convención mayoritaria <SIS>_DATASET_RAW", g.esquema_fuente(a, "zzz")[0] == "\"{{ var('ZZZ_DATASET_RAW') }}\"")
    (Path(a.models) / "dbt_project.yml").write_text("name: acme_dbt\nvars:\n  OTRA_VAR: raw_zzz\n", encoding="utf-8")
    check("F5 var existente cuyo valor es raw_<sis>", g.esquema_fuente(a, "zzz")[0] == "\"{{ var('OTRA_VAR') }}\"")
    (Path(a.models) / "acme_dbt/models/std_cust/__sources.yml").write_text(
        "version: 2\n\nsources:\n  - name: 'raw_zzz'\n    schema: \"{{ var('ZZZ_X') }}\"\n    description: Propia.\n    tables:\n"
        "      - name: 'q'\n", encoding="utf-8")
    check("F6 bloque raw_<sis> existente manda", g.esquema_fuente(a, "zzz") == ("\"{{ var('ZZZ_X') }}\"", "Propia."))

# ------------------------------------------------------------------ G28 quitar tablas del dominio anterior
DOS = PLANT + """
  - name: 'raw_zzz'
    schema: "{{ var('ZZZ_DATASET_RAW') }}"
    tables:
      - name: 't1'
      - name: 't2'
"""
q1 = g.yaml.safe_load(g.quitar_tablas_fuente(DOS, "zzz", ["t1"]))
check("Q1 quita solo la tabla pedida", [t["name"] for t in q1["sources"][1]["tables"]] == ["t2"], q1)
q2 = g.yaml.safe_load(g.quitar_tablas_fuente(DOS, "zzz", ["t1", "t2"]))
check("Q2 sin tablas se retira el bloque", [s_["name"] for s_ in q2["sources"]] == ["raw_flex"], q2)
check("Q3 sin el source no cambia nada", g.quitar_tablas_fuente(PLANT, "zzz", ["t1"]) == PLANT)

# ------------------------------------------------------------------ G26/G28 dev_merge contra origin/<rama dev>
with tempfile.TemporaryDirectory() as tmp:
    a = t68.montar(tmp)
    M = Path(a.models)
    (M / "acme_dbt/models/std_cust/__sources.yml").write_text(PLANT, encoding="utf-8")
    repo_git(M)
    nuevo, viejo = M / "acme_dbt/models/std_pay", M / "acme_dbt/models/std_old/zzz_t1"
    nuevo.mkdir(parents=True); viejo.mkdir(parents=True)
    (nuevo / "__sources.yml").write_text("version: 2\n\nsources:\n  - name: 'raw_adm'\n    schema: \"{{ var('ADM_DATASET_RAW') }}\"\n"
                                         "    tables:\n      - name: 'oficina'\n", encoding="utf-8")
    (viejo / "zzz_t1_hist.sql").write_text("select 1\n", encoding="utf-8")
    (M / "acme_dbt/models/std_old/__sources.yml").write_text(DOS.replace("raw_flex", "raw_otro"), encoding="utf-8")
    git(M, "add", "-A"); git(M, "commit", "-qm", "dev")
    git(M, "update-ref", f"refs/remotes/origin/{g.ENV_DEV}", "HEAD")
    git(M, "rm", "-rq", "acme_dbt/models/std_pay", "acme_dbt/models/std_old"); git(M, "commit", "-qm", "rama")   # la rama no los tiene
    g._LS.clear()
    g.OUT = Path(tmp) / "out"
    out = g.rutas("zzz")["out"]; out.mkdir(parents=True)
    resumen = [{"tabla": "zzz_t1", "estado": "LISTO", "fuente": ("pay", "zzz", "t1"),
                "viejos_dev": ["acme_dbt/models/std_old/zzz_t1"]},
               {"tabla": "zzz_t9", "estado": "BORRADOR", "fuente": ("pay", "zzz", "t9"), "viejos_dev": []}]
    notas = g.escribir_dev_merge(a, "zzz", out, resumen)
    fp = out / "dev_merge/models/acme_dbt/models/std_pay/__sources.yml"
    fo = out / "dev_merge/models/acme_dbt/models/std_old/__sources.yml"
    dp = g.yaml.safe_load(fp.read_text(encoding="utf-8")) if fp.exists() else {}
    check("D1 dominio que existe en dev: conserva el source de otro sistema",
          [s_["name"] for s_ in dp.get("sources", [])] == ["raw_adm", "raw_zzz"], dp)
    check("D2 solo tablas LISTO", [t["name"] for t in dp["sources"][1]["tables"]] == ["t1"], dp)
    do = g.yaml.safe_load(fo.read_text(encoding="utf-8")) if fo.exists() else {}
    check("D3 dominio anterior: sale la tabla retirada", [t["name"] for t in do["sources"][1]["tables"]] == ["t2"], do)
    check("D4 viejos_mod_dev.txt con la carpeta", (out / "viejos_mod_dev.txt").read_text().split() == ["acme_dbt/models/std_old/zzz_t1"])
    bases = (out / "dev_merge/BASES").read_text().split("\n")
    check("D5 BASES con el blob de la rama dev", all(len(l.split()[0]) == 40 for l in bases if l), bases)
    check("D6 notas en ESTADO", any("dev_merge" in n for n in notas), notas)

# ------------------------------------------------------------------ protección de la ingesta desplegada
GENY = {"source": {"csv": {"separator": "|"}}, "gcp": {"gcs": {"ln": {"regex": "nuevo"}},
        "composer": {"extraction": {"scheduling": "35 06 * * *"}}},
        "extractor": {"resources": {"requests": {"cpu": "400m"}},
                      "env": [{"key": "source.query_string", "value": "SELECT B"}, {"key": "source.batch_size", "value": 1000}]}}
DEP = """source:
  csv:
    separator: '|'
gcp:
  gcs:
    ln:
      regex: viejo
  composer:
    extraction:
      scheduling: '0 15 1 * *'
      timeout: 7200
extractor:
  resources:
    requests:
      cpu: 1000m
  env:
    - key: source.query_string
      value: SELECT A
    - key: source.batch_size
      value: 5000
    - key: csv.encoding
      value: ISO_8859_1
"""
import copy
y = copy.deepcopy(GENY)
cons = g.conservar_desplegado(y, DEP)
check("P1 tuning conservado (batch_size, resources, scheduling)", g.get_ref(y, "extractor.env#source.batch_size") == 5000
      and y["extractor"]["resources"]["requests"]["cpu"] == "1000m" and y["gcp"]["composer"]["extraction"]["scheduling"] == "0 15 1 * *", y)
check("P2 hojas que el generador no produce (timeout, csv.encoding)",
      y["gcp"]["composer"]["extraction"].get("timeout") == 7200 and g.get_ref(y, "extractor.env#csv.encoding") == "ISO_8859_1", y)
check("P3 consulta y regex los decide el generador", g.get_ref(y, "extractor.env#source.query_string") == "SELECT B"
      and y["gcp"]["gcs"]["ln"]["regex"] == "nuevo", y)
check("P4 informa lo conservado", "extractor.env#source.batch_size" in cons and "gcp.composer.extraction.timeout" in cons, cons)
check("P5 sin desplegado no cambia nada", g.conservar_desplegado(copy.deepcopy(GENY), "") == [])

# ------------------------------------------------------------------ respaldo de ediciones en in/
with tempfile.TemporaryDirectory() as tmp:
    out, din = Path(tmp) / "out", Path(tmp) / "in"
    f = out / "artifacts/x.yaml"; f.parent.mkdir(parents=True); din.mkdir()
    f.write_text("editado\n", encoding="utf-8")
    g.respaldar_ediciones(out, din, {"artifacts/x.yaml": g.sha("generado\n")}, ["artifacts/x.yaml"])
    import shutil
    shutil.rmtree(out)                                  # el usuario borra out/<sis>/out
    ed, _, _ = g.leer_ediciones(out, din)
    check("E1 lo editado sobrevive a borrar out/", ed.get("artifacts/x.yaml") == "editado\n", ed)

# ------------------------------------------------------------------ Gobierno: filas repetidas
with tempfile.TemporaryDirectory() as tmp:
    p = Path(tmp) / "zzz_gobierno.csv"
    with open(p, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["Nombre Tabla", "Nombre Columna", "Descripción Dato", "Clasificación", "Policy"])
        for t_ in ("T_A", "T_B", "T_B"):
            w.writerow([t_, "FECHA_CARGA", "Fecha", "Uso Interno", "Others"])
    _, msgs = g.leer_gobierno([p])
    check("G1 aviso de fila repetida", any("repetidas" in m and "T_B.FECHA_CARGA (2)" in m for m in msgs), msgs)

# ------------------------------------------------------------------ G29 filtro de la consulta DL 1.0
import json as _j
with tempfile.TemporaryDirectory() as tmp:
    c = Path(tmp) / "oracle/ods/usr/stg_x/cookiecutter.json"
    c.parent.mkdir(parents=True)
    c.write_text(_j.dumps({"table_name": "USR.STG_X", "oracle": {
        "cols": "A,TO_CHAR(SYSDATE, 'YYYY-MM-DD') AS FECHA_CARGA",
        "query": "SELECT A,TO_CHAR(SYSDATE, 'YYYY-MM-DD') AS FECHA_CARGA FROM USR.STG_X WHERE PERIODO = TO_CHAR(TRUNC(SYSDATE-20),'YYYYMM')"}}),
        encoding="utf-8")
    info = g.index_v1(tmp)["STG_X"][0]
    check("W1 DL 1.0: se lee el WHERE", info["where"] == "PERIODO = TO_CHAR(TRUNC(SYSDATE-20),'YYYYMM')", info["where"])
    check("W2 DL 1.0 sin WHERE", g.partes_sql("SELECT A FROM X")["where"] == "")
src = (GEN / "gen_ingestas.py").read_text(encoding="utf-8")
check("W3 prioridad: DL 2.0 desplegado y luego DL 1.0", src.index('filtro_dl2 = p2["where"]') < src.index('filtro_dl2, q2_origen = src1["where"], "DL 1.0"'))

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
sys.exit(0 if all(RES) else 1)
