#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.8 (G1 secretos cipher, G2 valores manuales ajenos, G3 snapshot sin llave_unica, G7 llaves del
sistema fuera de su grupo, G8 grupo por sistema en variables.yaml, H1 encabezado de Excel). Todo ficticio.
Uso: python3 tests/test_v68.py   (desde /home/claude/pub)."""
import importlib.util, io, contextlib, json, os, re, sys, tempfile
from collections import defaultdict
from pathlib import Path
from types import SimpleNamespace

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True


def cargar(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


g = cargar("gen68", GEN / "gen_ingestas.py")
RES = []
OUT0 = g.OUT
os.chdir(tempfile.gettempdir())


def check(nombre, cond, detalle=""):
    RES.append(bool(cond))
    print(("PASS" if cond else "FAIL"), nombre, ("" if cond else f"-> {detalle}"))


# ------------------------------------------------------------------ fixtures ficticios
PLANTILLA = """# plantilla ficticia
source:
  system: <sis>
  periodicity: daily
gcp:
  composer:
    extraction:
      scheduling: "35 06 * * *"
  gcs:
    ln:
      regex: x
  bigquery:
    raw:
      raw_table: x
    trf_steps:
      - dbt_model: x
extractor:
  env:
    - key: source.query_string
      value: x
  # [CIFRADO] type: cipher
  # [CIFRADO] secret_host: <referencia_secreto_host>
  # [CIFRADO] hashicorp_secret_path: "{<SIS>_OCI_SECRET_PATH}"
  # [CIFRADO] external_secret: "{<SIS>_OCI_SECRET}"
  # [CIFRADO] hashicorp_secret_user: literal-no-permitido
  # [CIFRADO] otro_campo: "{<SIS>_OCI_SECRET}"
"""
BLOQUE = """      EMAIL_ALERTAS: 'a@x.test'
      START_TOPIC: 't'
      START_TOPIC_CIPHER: 't'
      START_TOPIC_CIPHER_PROJECT: 'p'
      SM_PROJECT_ID: 'p'
      K8S-NAMESPACE: 'n'
      PT_IU_OTHERS: 'pt'

      # Buckets GCP & Connections JDBC | CIPHER
      # AAA
      AAA_RAW_DATASET: 'a'

      # Policy tags
      PT_X: 'p'
"""
VARS = "enviroments:\n  - co-dev:\n" + BLOQUE + "  - co-prd:\n" + BLOQUE
SIBLING = """source:
  system: zzz
gcp:
  bigquery:
    raw:
      raw_table: old
extractor:
  type: cipher
  secret_host: '{ZZZ_OCI_SECRET_HOST}'
  hashicorp_secret_path: '{ZZZ_OCI_SECRET_PATH}'
  external_secret: '{ZZZ_OCI_SECRET}'
  query_string: SELECT A FROM {ZZZ_OWNER_DB}.OLD
"""


def montar(tmp, variables=VARS, sibling=False):
    tmp = Path(tmp)
    art, mod = tmp / "acme-artifacts", tmp / "acme-models"
    (art / "co/data_source").mkdir(parents=True)
    (art / "ci/checks/templates").mkdir(parents=True)
    (tmp / "acme-legacy").mkdir()
    (art / "co/variables.yaml").write_text(variables, encoding="utf-8")
    (art / "ci/checks/templates/ingesta.yaml").write_text(PLANTILLA, encoding="utf-8")
    (art / "ci/checks/templates/esquema.json").write_text(json.dumps({"labels": {}, "schema": []}), encoding="utf-8")
    if sibling:
        (art / "co/data_source/zzz/old").mkdir(parents=True)
        (art / "co/data_source/zzz/old/zzz_old.yaml").write_text(SIBLING, encoding="utf-8")
    (mod / "acme_dbt/models/std_cust").mkdir(parents=True)
    (mod / "acme_dbt/dbt_project.yml").write_text("name: acme_dbt\nvars:\n  PT_X: 'x'\n  PT_IU_OTHERS: 'y'\n", encoding="utf-8")
    cat = tmp / "policy_tags.csv"
    cat.write_text("nomenclatura;policy_tag;clasificacion;ejemplos_de_campos;palabras_clave;no_clasificar_aqui\n"
                   "PT_IU_OTHERS;Others;Publico;;;\n", encoding="utf-8")
    return SimpleNamespace(artifacts=art, models=mod, ingdfw=tmp / "acme-legacy", catalogo=str(cat), repos=None,
                           force=False, sin_prueba=True, tablas_pos=None, tablas=None)


def fila(sis, tabla, extractor="jdbc", estrategia="snapshot", llave="POR_CONFIRMAR", **kw):
    r = {k: d for k, _, d in g.FILA}
    S = sis.upper()
    r.update(sistema=sis, tabla=tabla, tabla_origen=f"STG_ORC_{tabla.upper()}", sistema_origen=sis, dominio="cust",
             subdominio="cust", extractor=extractor, tecnologia="oracle", tabla_fuente=tabla.upper(), ticket="T-1", caso="C",
             conexion="{%s_HOST}" % S if extractor == "cipher" else "{JDBC_%s}" % S, owner_db="{%s_OWNER_DB}" % S,
             usuario="{USER_%s_CREDENTIALS}" % S, password="{PASS_%s_CREDENTIALS}" % S, estrategia=estrategia,
             llave_unica=llave, raw_table=tabla, dbt_model=f"{sis}_{tabla}_hist", ontology="o", data_owner="do",
             data_steward="ds", data_custodian="dc", owner="ow")
    r.update(kw)
    return r


def correr(tmp, a, filas, sis="zzz", propuestas=None):
    """paso_render sobre repos ficticios. -> (resumen, carpeta out/<sis>/out, propuestas)"""
    g.OUT = Path(tmp) / "out"
    R = g.rutas(sis)
    R["in"].mkdir(parents=True, exist_ok=True)
    R["out"].mkdir(parents=True, exist_ok=True)
    g.escribir_tablas(R["tablas"], filas)
    g.write_csv(R["columnas"], [{"tabla": f"{sis}_{f['tabla']}", "orden": "1", "columna": "COL1", "origen": "ddl", "incluir": "sí",
                                 "tipo_std": "STRING", "descripcion": "d", "policy_tag": "PT_IU_OTHERS",
                                 "estado_gobierno": "aprobado"} for f in filas], g.COLUMNAS)
    pr = propuestas if propuestas is not None else defaultdict(dict)
    with contextlib.redirect_stdout(io.StringIO()):
        res = g.paso_render(a, sis, pr, {})
    return res, R["out"], pr


def schema(out, sis, tabla):
    return (out / f"models/acme_dbt/models/std_cust/{sis}_{tabla}/schema.yml").read_text(encoding="utf-8")


def yaml_t(out, sis, tabla):
    return (out / f"artifacts/co/data_source/{sis}/{tabla}/{sis}_{tabla}.yaml").read_text(encoding="utf-8")


def modelo(res, tabla):
    return next(r for r in res if r["tabla"] == tabla)


# ------------------------------------------------------------------ G3. snapshot sin llave_unica
with tempfile.TemporaryDirectory() as tmp:
    a = montar(tmp)
    res, out, _ = correr(tmp, a, [fila("zzz", "t1", estrategia="snapshot"),
                                  fila("zzz", "t2", estrategia="snapshot", llave="COL1"),
                                  fila("zzz", "t3", estrategia="incremental"),
                                  fila("zzz", "t4", estrategia="cdc_hash"),
                                  fila("zzz", "t5", estrategia="POR_CONFIRMAR")])
    r1, r2, r3, r4, r5 = (modelo(res, f"zzz_t{i}") for i in range(1, 6))
    check("G3a snapshot confirmado sin llave_unica: no pide completar llave_unica",
          not any("llave_unica" in p for p in r1["pend"]), r1["pend"])
    check("G3b snapshot sin llave_unica: línea informativa en extra",
          "snapshot sin llave_unica: schema.yml sin prueba de unicidad" in r1["extra"], r1["extra"])
    s1 = schema(out, "zzz", "t1")
    d1 = g.load_refyaml(s1)
    check("G3c schema.yml sin llave: data_tests vacío y sin POR_CONFIRMAR",
          d1["models"][0]["data_tests"] == [] and g.PEND not in s1, d1["models"][0].get("data_tests"))
    s2 = g.load_refyaml(schema(out, "zzz", "t2"))
    pr2 = s2["models"][0]["data_tests"][0]["dbt_utils.unique_combination_of_columns"]["combination_of_columns"]
    check("G3d snapshot con llave_unica: conserva la prueba de unicidad", pr2 == ["col1"], pr2)
    check("G3e snapshot con llave_unica: sin la línea informativa", "snapshot sin llave_unica: schema.yml sin prueba de unicidad" not in r2["extra"], r2["extra"])
    check("G3f incremental sin llave_unica sigue pendiente (estrategia + completar)",
          any("requiere llave_unica" in p for p in r3["pend"]) and any("completar" in p and "llave_unica" in p for p in r3["pend"]), r3["pend"])
    check("G3g cdc_hash sin llave_unica sigue pendiente", any("completar" in p and "llave_unica" in p for p in r4["pend"]), r4["pend"])
    check("G3h estrategia sin confirmar sigue pidiendo llave_unica", any("completar" in p and "llave_unica" in p for p in r5["pend"]), r5["pend"])
    check("G3i modelo_schema directo: llave vacía -> [] y con llave -> prueba",
          g.load_refyaml(g.model_schema({**fila("zzz", "t1"), "dbt_model": "zzz_t1_hist", "ticket": "T"}, [{"columna": "A", "descripcion": "d", "policy_tag": "PT_X"}]))
          ["models"][0]["data_tests"] == [])


# ------------------------------------------------------------------ G1. secretos cipher
with tempfile.TemporaryDirectory() as tmp:
    a = montar(tmp, sibling=True)
    res, out, pr = correr(tmp, a, [fila("zzz", "t2", extractor="cipher")])
    txt = yaml_t(out, "zzz", "t2")
    d = g.load_refyaml(txt)
    ex = d["extractor"]
    check("G1a secret_host = {ZZZ_SECRET_HOST}", ex["secret_host"] == "{ZZZ_SECRET_HOST}", ex.get("secret_host"))
    check("G1b hashicorp_secret_path = {ZZZ_HASHICORP_SECRET_PATH}", ex["hashicorp_secret_path"] == "{ZZZ_HASHICORP_SECRET_PATH}", ex.get("hashicorp_secret_path"))
    check("G1c external_secret y hashicorp_secret_user = {ZZZ_HASHICORP_SECRET_USER}",
          ex["external_secret"] == ex["hashicorp_secret_user"] == "{ZZZ_HASHICORP_SECRET_USER}", (ex.get("external_secret"), ex.get("hashicorp_secret_user")))
    check("G1d sin OCI_SECRET (ni de plantilla, ni de tabla hermana, ni en otros campos)", "OCI_SECRET" not in txt, [l for l in txt.splitlines() if "OCI" in l])
    check("G1e ningún secreto literal ni plantilla <...>", all(re.fullmatch(r"\{[A-Z0-9_]+\}", ex[k]) for k in
          ("secret_host", "hashicorp_secret_path", "external_secret", "hashicorp_secret_user")) and not g.PH.search(txt))
    claves = {"ZZZ_SECRET_HOST", "ZZZ_HASHICORP_SECRET_PATH", "ZZZ_HASHICORP_SECRET_USER"}
    check("G1f las 3 llaves cuentan como usadas (usos de la tabla)", claves <= set(modelo(res, "zzz_t2")["usos"]), modelo(res, "zzz_t2")["usos"])
    check("G1g propuestas con '' en ambos bloques", all(pr[e].get(k, ("x",))[0] == "" and k in pr[e] for e in ("co-dev", "co-prd") for k in claves), dict(pr))
    vtxt = (out / "artifacts/co/variables.yaml").read_text(encoding="utf-8")
    check("G1h variables.yaml de out/ trae las 3 llaves en los dos bloques y ninguna OCI",
          all(vtxt.count(f"{k}: ''") == 2 for k in claves) and "OCI" not in vtxt, vtxt)
    md = (out / "ESTADO.md").read_text(encoding="utf-8")
    check("G1i ESTADO.md lista las llaves nuevas y no menciona OCI_SECRET", all(f"| {k} |" in md for k in claves) and "OCI_SECRET" not in md)
    j = yaml_t(out, "zzz", "t2")
    check("G1j la variante jdbc no emite secretos cipher",
          all(k not in g.load_refyaml(yaml_t(correr(tmp, a, [fila("zzz", "t9")])[1], "zzz", "t9")).get("extractor", {}) for k in ("secret_host", "hashicorp_secret_path")))


# ------------------------------------------------------------------ G2. valores manuales de otros sistemas
with tempfile.TemporaryDirectory() as tmp:
    a = montar(tmp)
    res, out, pr = correr(tmp, a, [fila("zzz", "t2", extractor="cipher")])
    vp = out / "artifacts/co/variables.yaml"
    t0 = vp.read_text(encoding="utf-8")
    t1 = t0.replace("      EMAIL_ALERTAS: 'a@x.test'\n", "      EMAIL_ALERTAS: 'a@x.test'\n      LLAVE_AJENA: 'valor-ajeno-123'\n", 1)
    t1 = t1.replace("ZZZ_OWNER_DB: ''   # PENDIENTE valor co-dev", "ZZZ_OWNER_DB: 'own_dev'   # PENDIENTE valor co-dev")
    t1 = t1.replace("USER_ZZZ_CREDENTIALS: ''   # PENDIENTE valor co-dev", "USER_ZZZ_CREDENTIALS: 'usr_dev'   # PENDIENTE valor co-dev")
    vp.write_text(t1, encoding="utf-8")
    res, out, pr = correr(tmp, a, [fila("zzz", "t2", extractor="cipher")])
    v2 = vp.read_text(encoding="utf-8")
    md = (out / "ESTADO.md").read_text(encoding="utf-8")
    check("G2a llave ajena no se vuelve a proponer", "LLAVE_AJENA" not in v2 and "valor-ajeno-123" not in v2, v2)
    check("G2b llave que usa el sistema conserva el valor manual", "ZZZ_OWNER_DB: 'own_dev'" in v2, v2)
    check("G2c llave propuesta por el generador conserva el valor manual", "USER_ZZZ_CREDENTIALS: 'usr_dev'" in v2, v2)
    check("G2d ESTADO.md lista la ignorada solo por nombre", "LLAVE_AJENA" in md and "valor-ajeno-123" not in md, md[-600:])
    check("G2e el valor manual conservado no aparece en ESTADO.md", "own_dev" not in md and "usr_dev" not in md)
    res, out, pr = correr(tmp, a, [fila("zzz", "t2", extractor="cipher")])
    check("G2f corrida siguiente estable (la advertencia ya no aplica)", "LLAVE_AJENA" not in (out / "ESTADO.md").read_text(encoding="utf-8"))


# ------------------------------------------------------------------ G7 / G8. grupo por sistema en variables.yaml
CAB = "      # Buckets GCP & Connections JDBC | CIPHER"
BASE_V = """enviroments:
  - co-dev:
      EMAIL_ALERTAS: 'a@x.test'
{loose_dev}
{cab}
      # AAA
      AAA_RAW_DATASET: 'a'

      # CCC
      CCC_RAW_DATASET: 'c'

      # EEE
      EEE_RAW_DATASET: 'e'

      # Policy tags
      PT_X: 'p'
  - co-prd:
      EMAIL_ALERTAS: 'a@x.test'
{loose_prd}
{cab}
      # AAA
      AAA_RAW_DATASET: 'a'

      # CCC
      CCC_RAW_DATASET: 'c'

      # EEE
      EEE_RAW_DATASET: 'e'

      # Policy tags
      PT_X: 'p'
"""


def base(loose_dev="", loose_prd="", cab=CAB):
    return BASE_V.format(loose_dev=loose_dev, loose_prd=loose_prd, cab=cab)


def prop(sis, claves, valores=None):
    return {e: {k: ((valores or {}).get((e, k), ""), (valores or {}).get((e, k + "#c"), f"PENDIENTE valor {e}")) for k in claves}
            for e in ("co-dev", "co-prd")}


def unir(*ps):
    out = {"co-dev": {}, "co-prd": {}}
    for p in ps:
        for e in out:
            out[e].update(p[e])
    return out


def grupo(txt, env, sis):
    """Líneas del grupo `# <SIS>` de un bloque (de su encabezado al siguiente encabezado de grupo / sección)."""
    ls = txt.splitlines()
    i0 = next(i for i, l in enumerate(ls) if l.strip() == f"{env}:" or l.strip() == f"- {env}:")
    h = next(i for i in range(i0, len(ls)) if ls[i].strip() == f"# {sis.upper()}")
    j = h + 1
    while j < len(ls) and (not ls[j].strip() or not ls[j].lstrip().startswith("#")) and not ls[j].lstrip().startswith("- "):
        j += 1
    return [l for l in ls[h:j]]


def lin(k, env, v="", c=None):
    return f"      {k}: '{v}'" + (f"   # {c}" if c is not None else f"   # PENDIENTE valor {env}")


JDBC = ["BBB_RAW_DATASET", "BBB_LND_BUCKET", "BBB_RAW_BUCKET", "JDBC_BBB", "USER_BBB_CREDENTIALS", "PASS_BBB_CREDENTIALS", "BBB_OWNER_DB"]
CIPH = ["DDD_RAW_DATASET", "DDD_LND_BUCKET", "DDD_RAW_BUCKET", "DDD_HOST", "DDD_PORT", "DDD_SID", "USER_DDD_CREDENTIALS",
        "PASS_DDD_CREDENTIALS", "DDD_OWNER_DB", "DDD_HASHICORP_SECRET_PATH", "DDD_SECRET_HOST", "DDD_HASHICORP_SECRET_USER"]

# G8: jdbc (bbb) y cipher (ddd) en el mismo archivo; el cipher sin USER/PASS en propuestas (se agregan vacíos)
with contextlib.redirect_stdout(io.StringIO()):
    pj = prop("bbb", ["BBB_RAW_DATASET", "BBB_RAW_BUCKET", "BBB_LND_BUCKET", "BBB_OWNER_DB", "PASS_BBB_CREDENTIALS", "USER_BBB_CREDENTIALS", "JDBC_BBB"],
              {("co-dev", "BBB_RAW_DATASET"): "raw_bbb", ("co-dev", "BBB_RAW_DATASET#c"): "sugerido"})
    pc = prop("ddd", ["DDD_SECRET_HOST", "DDD_SID", "DDD_HASHICORP_SECRET_USER", "DDD_HOST", "DDD_PORT", "DDD_OWNER_DB",
                      "DDD_HASHICORP_SECRET_PATH", "DDD_RAW_BUCKET"])
    t1, n1 = g.fusionar_variables(base(), pj, titulo="bbb")
    t2, n2 = g.fusionar_variables(t1, pc, titulo="ddd")
exp_b_dev = ["      # BBB", lin("BBB_RAW_DATASET", "co-dev", "raw_bbb", "sugerido"), lin("BBB_LND_BUCKET", "co-dev"), lin("BBB_RAW_BUCKET", "co-dev"), "",
             lin("JDBC_BBB", "co-dev"), lin("USER_BBB_CREDENTIALS", "co-dev"), lin("PASS_BBB_CREDENTIALS", "co-dev"), lin("BBB_OWNER_DB", "co-dev")]
exp_b_prd = ["      # BBB", lin("BBB_RAW_DATASET", "co-prd"), lin("BBB_LND_BUCKET", "co-prd"), lin("BBB_RAW_BUCKET", "co-prd"), "",
             lin("JDBC_BBB", "co-prd"), lin("USER_BBB_CREDENTIALS", "co-prd"), lin("PASS_BBB_CREDENTIALS", "co-prd"), lin("BBB_OWNER_DB", "co-prd")]
# BBB_LND_BUCKET: propuesto sin valor; las que no se propusieron no se inventan (ver abajo)
exp_d = lambda e: ["      # DDD", lin("DDD_RAW_BUCKET", e), "",
                   lin("DDD_HOST", e), lin("DDD_PORT", e), lin("DDD_SID", e), lin("USER_DDD_CREDENTIALS", e), lin("PASS_DDD_CREDENTIALS", e),
                   lin("DDD_OWNER_DB", e), "",
                   lin("DDD_HASHICORP_SECRET_PATH", e), lin("DDD_SECRET_HOST", e), lin("DDD_HASHICORP_SECRET_USER", e)]
gb_dev, gb_prd = grupo(t2, "co-dev", "bbb"), grupo(t2, "co-prd", "bbb")
gd_dev, gd_prd = grupo(t2, "co-dev", "ddd"), grupo(t2, "co-prd", "ddd")
strip_tail = lambda ls: ls[:len(ls) - next(i for i, l in enumerate(reversed(ls)) if l.strip())] if ls and not ls[-1].strip() else ls
check("G8a grupo jdbc (dev): texto exacto, orden fijo y subgrupos con una línea en blanco", strip_tail(gb_dev) == exp_b_dev, (gb_dev, exp_b_dev))
check("G8b grupo jdbc (prd): misma estructura que dev", strip_tail(gb_prd) == exp_b_prd, gb_prd)
check("G8c grupo cipher (dev): HOST/PORT/SID + USER/PASS vacías + OWNER, y subgrupo de secretos", strip_tail(gd_dev) == exp_d("co-dev"), (gd_dev, exp_d("co-dev")))
check("G8d grupo cipher (prd): misma estructura que dev", strip_tail(gd_prd) == exp_d("co-prd"), gd_prd)
check("G8e las llaves del grupo que el sistema no usa no se inventan (ddd sin DATASET/LND_BUCKET)",
      "DDD_RAW_DATASET" not in t2 and "DDD_LND_BUCKET" not in t2)
orden = lambda ls: [l.strip().lstrip("# ") for l in ls if l.strip().startswith("# ")]
sec_dev = t2.split("co-prd:")[0]
check("G8f orden alfabético entre grupos de sistema dentro de la sección (AAA, BBB, CCC, DDD, EEE) y antes de Policy tags",
      orden(sec_dev.splitlines()) == ["Buckets GCP & Connections JDBC | CIPHER", "AAA", "BBB", "CCC", "DDD", "EEE", "Policy tags"],
      orden(sec_dev.splitlines()))
check("G8g una línea en blanco antes del siguiente sistema y de la siguiente sección",
      "      PASS_BBB_CREDENTIALS: ''" in t2 and re.search(r"BBB_OWNER_DB: '[^\n]*\n\n      # CCC\n", t2) and re.search(r"DDD_HASHICORP_SECRET_USER: '[^\n]*\n\n      # EEE\n", t2),
      t2[:1800])
check("G8h no se altera lo existente (AAA, CCC, EEE, Policy tags y EMAIL_ALERTAS intactos) y sin llaves duplicadas",
      all(x in t2 for x in ("AAA_RAW_DATASET: 'a'", "CCC_RAW_DATASET: 'c'", "EEE_RAW_DATASET: 'e'", "PT_X: 'p'", "EMAIL_ALERTAS: 'a@x.test'"))
      and not any(any(g.duplicadas(t2.splitlines(), (b[0] + 1, b[1])).values()) for b in (g.bloque_env(t2.splitlines(), e) for e in ("co-dev", "co-prd")))
      and not n1 + n2, (n1, n2))
with contextlib.redirect_stdout(io.StringIO()):
    t3, n3 = g.fusionar_variables(t2, unir(pj, pc), titulo="bbb")
    t4, n4 = g.fusionar_variables(t3, unir(pj, pc), titulo="ddd")
check("G8i idempotente: repetir la fusión no cambia el texto", t4 == t2 and not n3 + n4, (n3, n4))
sin_sec = base(cab="      # Otra sección")
with contextlib.redirect_stdout(io.StringIO()):
    t5, n5 = g.fusionar_variables(sin_sec, pj, titulo="bbb")
check("G8j sin la sección: se avisa y se usa el criterio anterior (grupo # BBB presente, sin mover nada)",
      any("no se encontró la sección" in n for n in n5) and "BBB_OWNER_DB" in t5 and "# bbb" in t5.lower(), n5)

# G7: llaves del sistema sueltas en el bloque -> se mueven al grupo
loose_dev = "      USER_BBB_CREDENTIALS: 'u_dev'   # nota del equipo\n      PASS_BBB_CREDENTIALS: 'p_dev'\n      BBB_OWNER_DB: 'own'   # esquema"
loose_prd = "      BBB_OWNER_DB: 'own_prd'"
with contextlib.redirect_stdout(io.StringIO()):
    t6, n6 = g.fusionar_variables(base(loose_dev, loose_prd), pj, titulo="bbb")
gb6 = grupo(t6, "co-dev", "bbb")
check("G7a la llave suelta se mueve al grupo con su valor y su comentario",
      "      USER_BBB_CREDENTIALS: 'u_dev'   # nota del equipo" in gb6 and "      PASS_BBB_CREDENTIALS: 'p_dev'" in gb6
      and "      BBB_OWNER_DB: 'own'   # esquema" in gb6, gb6)
check("G7b sin duplicados: cada llave una sola vez por bloque",
      all(t6.count(f"{k}:") == 2 for k in ("USER_BBB_CREDENTIALS", "PASS_BBB_CREDENTIALS", "BBB_OWNER_DB")), t6)
check("G7c el orden del grupo es el fijo aunque la suelta venga desordenada",
      [l.split(":")[0].strip() for l in gb6 if ":" in l] == ["BBB_RAW_DATASET", "BBB_LND_BUCKET", "BBB_RAW_BUCKET", "JDBC_BBB", "USER_BBB_CREDENTIALS", "PASS_BBB_CREDENTIALS", "BBB_OWNER_DB"], gb6)
check("G7d paridad: la llave que solo estaba suelta en dev sale vacía en prd, la que estaba en prd conserva su valor",
      "      USER_BBB_CREDENTIALS: ''   # PENDIENTE valor co-prd" in t6 and "      BBB_OWNER_DB: 'own_prd'" in t6, t6)
check("G7e el reporte lista solo nombres (sin valores)",
      any("movidas" in n and "USER_BBB_CREDENTIALS" in n and "u_dev" not in n and "own" not in n for n in n6), n6)
check("G7f el control de la fusión no marca error (sin aviso de ubicación ordenada fallida)", not any("falló" in n for n in n6), n6)

# G7 con grupo existente del sistema (mal ordenado + clave ajena al grupo): se reconstruye en el sitio y conserva lo desconocido
grp_viejo = "      # BBB\n      PASS_BBB_CREDENTIALS: 'p'\n      BBB_NOTAS: 'x'\n      JDBC_BBB: 'jdbc:q'   # url\n"
tv = base().replace("      # CCC\n", grp_viejo + "\n      # CCC\n", 1)
with contextlib.redirect_stdout(io.StringIO()):
    t7, n7 = g.fusionar_variables(tv, pj, titulo="bbb")
g7 = [l for l in grupo(t7, "co-dev", "bbb")]
ks7 = [l.split(":")[0].strip() for l in g7 if ":" in l]
check("G7g grupo existente: se reordena al formato, conserva valor/comentario y deja lo desconocido al final",
      ks7.index("JDBC_BBB") < ks7.index("PASS_BBB_CREDENTIALS") and ks7[-1] == "BBB_NOTAS" and "      JDBC_BBB: 'jdbc:q'   # url" in g7
      and t7.count("# BBB") == 2 and t7.count("JDBC_BBB:") == 2, g7)


# ------------------------------------------------------------------ H1. encabezado de Excel en la lista
with tempfile.TemporaryDirectory() as tmp:
    p = Path(tmp) / "new_migration_tables_to_dl2.csv"
    crudo = ("Tabla de origen ;Sistema de origen;Dominio;Subdominio;Extractor (JDBC | CIPHER)\n"
             "STG_ORC_T1;zzz;cust;cust;CIPHER\nSTG_ORC_T2;zzz;cust;cust;jdbc\n").encode("cp1252")
    p.write_bytes(crudo)
    filas = g.leer_lista(p)
    check("H1a encabezado de Excel -> columnas canónicas", filas and all(k in filas[0] for k in ("tabla_origen", "sistema_origen", "dominio", "subdominio", "extractor")), filas[:1])
    check("H1b valores leídos", [(r["tabla_origen"], r["sistema_origen"], r["extractor"]) for r in filas] == [("STG_ORC_T1", "zzz", "CIPHER"), ("STG_ORC_T2", "zzz", "jdbc")], filas)
    check("H1c no reescribe el archivo del usuario", p.read_bytes() == crudo)
    check("H1d el generador encuentra filas (tabla_origen no vacío)", len([r for r in filas if r.get("tabla_origen")]) == 2)
    p.write_text("tabla_origen;sistema_origen;dominio;subdominio;extractor\nSTG_ORC_T3;zzz;cust;cust;jdbc\n", encoding="utf-8")
    f2 = g.leer_lista(p)
    check("H1e encabezado canónico sigue funcionando", f2 and f2[0]["tabla_origen"] == "STG_ORC_T3" and f2[0]["extractor"] == "jdbc", f2)
    p.write_text("tabla_origen;Tabla de origen;sistema_origen;dominio;subdominio\nCANON;ALIAS;zzz;cust;cust\n", encoding="utf-8")
    check("H1f si vienen ambos nombres gana el canónico", g.leer_lista(p)[0]["tabla_origen"] == "CANON")


# ------------------------------------------------------------------ varios
check("V1 VERSION 6.11.1", g.VERSION == "6.11.1")
src = (GEN / "gen_ingestas.py").read_text(encoding="utf-8")
check("V2 el generador ya no emite OCI_SECRET (solo la constante de reescritura y su docstring)",
      all("OCI_VIEJO" in l or "referencia vieja" in l for l in src.splitlines() if "OCI_SECRET" in l),
      [l for l in src.splitlines() if "OCI_SECRET" in l])
check("V3 archivo UTF-8 con LF", b"\r" not in (GEN / "gen_ingestas.py").read_bytes())
g.OUT = OUT0

# v6.8.1: nombres = tabla de origen tal cual (sin quitar stg_ ni heredar carpeta existente)
_row = lambda to, so: {"tabla_origen": to, "sistema_origen": so}
_, _, _, _, s1, t1 = g.resolver(_row("ADMIPROD.ADB_PERSONA", "ADMIPROD"), {}, {}, [], {})
check("N1 admiprod.adb_persona -> adb_persona", t1 == "adb_persona", t1)
_, _, _, _, s2, t2 = g.resolver(_row("SX.stg_sql_tabla1", "SX"), {}, {}, [], {})
check("N2 stg_sql_tabla1 conserva el prefijo", t2 == "stg_sql_tabla1" and s2 == "sx", (s2, t2))
_hit = {"STG_SQL_TABLA1": {"sistema": "sx", "tabla": "tabla1", "raw_table": "tabla1", "dbt_models": ["sx_x_aggr"]}}
_, _, _, h3, s3, t3 = g.resolver(_row("SX.stg_sql_tabla1", "SX"), {}, _hit, [], {})
check("N3 no hereda la carpeta existente", t3 == "stg_sql_tabla1" and h3 is not None, t3)

# v6.8.2: tabla_fuente y tecnología de la tabla tal cual (stg_sql_* en el ODS Oracle), no del origen sin prefijo
import json as _j, csv as _c, tempfile as _tf, contextlib as _cl, io as _io
_T = Path(_tf.mkdtemp())
(_T / "art/co").mkdir(parents=True); (_T / "art/co/variables.yaml").write_text("environments:\n- env-dev:\n    X: '1'\n- env-prd:\n    X: '1'\n")
(_T / "mod").mkdir()
for _rel, _tn, _cols in (("oracle/ods/usr_stg_sql/stg_sql_tabla1", "USR_STG_SQL.STG_SQL_TABLA1", "COL_A, COL_B"),
                         ("sqlserver/grcc/tabla1", "dbo.TABLA1", "OTRA")):
    (_T / "ing" / _rel).mkdir(parents=True)
    (_T / "ing" / _rel / "cookiecutter.json").write_text(_j.dumps({"table_name": _tn, "src": {"cols": _cols, "query": "SELECT 1 FROM x.y"}}))
(_T / "pt.csv").write_text("nomenclatura;policy_tag;clasificacion;ejemplos_de_campos;palabras_clave;no_clasificar_aqui\nPT_IU_OTHERS;Others;IU;;;\n")
_tp = _T / "sx_tablas.csv"
with open(_tp, "w", newline="", encoding="utf-8-sig") as _f:
    _w = _c.writer(_f, delimiter=";"); _w.writerow(["tabla_origen", "sistema_origen", "dominio", "subdominio"]); _w.writerow(["SX.stg_sql_tabla1", "SX", "x", "y"])
_a = SimpleNamespace(repos=None, artifacts=str(_T / "art"), models=str(_T / "mod"), ingdfw=str(_T / "ing"), tablas_pos=str(_tp), tablas=None,
                     catalogo=str(_T / "pt.csv"), adoptar=False)
with _cl.redirect_stdout(_io.StringIO()):
    g.cmd_scan(_a)
_r = next(_c.DictReader(open(_tp, encoding="utf-8-sig"), delimiter=";"))
_e = next(iter(_j.loads((_T / ".estado.json").read_text()).values()))
check("N4 tabla_fuente = STG_SQL_TABLA1", _r["tabla_fuente"] == "STG_SQL_TABLA1", _r["tabla_fuente"])
check("N5 raw/dbt según la regla", _r["raw_table"] == "stg_sql_tabla1" and _r["dbt_model"] == "sx_stg_sql_tabla1_hist", (_r["raw_table"], _r["dbt_model"]))
check("N6 tecnología de DL 1.0 (oracle), no del prefijo", _e["tecnologia"] == "oracle", _e["tecnologia"])

# v6.8.3: tipos numéricos y con zona horaria
_dt = lambda t, p="", e="": g.ddl_tipo({"data_type": t, "data_precision": p, "data_scale": e})
check("T1 NUMBER(10,0) -> INT64", _dt("NUMBER", "10", "0") == "INT64")
check("T2 NUMBER(38,0) -> BIGNUMERIC", _dt("NUMBER", "38", "0") == "BIGNUMERIC", _dt("NUMBER", "38", "0"))
check("T3 NUMBER(*,0) -> NUMERIC", _dt("NUMBER", "", "0") == "NUMERIC")
check("T4 NUMBER(20,12) -> BIGNUMERIC", _dt("NUMBER", "20", "12") == "BIGNUMERIC")
check("T5 NUMBER(15,2) -> NUMERIC", _dt("NUMBER", "15", "2") == "NUMERIC")
check("T6 TIMESTAMP(6) WITH TIME ZONE -> TIMESTAMP", _dt("TIMESTAMP(6) WITH TIME ZONE") == "TIMESTAMP")
check("T7 TIMESTAMP(6) -> DATETIME", _dt("TIMESTAMP(6)") == "DATETIME")
_sel, _ = g._sql_partes({"dominio": "x", "subdominio": "y", "sistema": "s", "periodicidad": "daily", "available_time": "0900",
                         "permanence": "3y"}, [{"columna": "A", "tipo_std": "BIGNUMERIC"}, {"columna": "B", "tipo_std": "TIMESTAMP"}], "false")
check("T8 casts BIGNUMERIC y TIMESTAMP", "AS BIGNUMERIC" in _sel and "AS TIMESTAMP" in _sel, _sel)

# v6.8.4: la carpeta del modelo la define el dominio de la lista
with tempfile.TemporaryDirectory() as tmp:
    a = montar(tmp)
    viejo = a.models / "acme_dbt/models/std_otro/zzz_t9"
    viejo.mkdir(parents=True)
    (viejo / "zzz_t9_hist.sql").write_text("select 1\n", encoding="utf-8")
    res, out, _ = correr(tmp, a, [fila("zzz", "t9")])
    r9 = modelo(res, "zzz_t9")
    check("D1 modelo generado en std_<dominio de la lista>", (out / "models/acme_dbt/models/std_cust/zzz_t9/zzz_t9_hist.sql").exists())
    check("D2 no se genera en la carpeta del modelo existente", not (out / "models/acme_dbt/models/std_otro").exists())
    check("D3 aviso del modelo en otra carpeta", any("otra carpeta/dominio" in x and "std_otro" in x for x in r9["extra"]), r9["extra"])

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
sys.exit(0 if all(RES) else 1)
