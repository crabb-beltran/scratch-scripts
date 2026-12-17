#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.7 publicable (prueba de conexión permanente, cron_prueba, cargar_cliente, index_dl2). Todo ficticio.
Uso: python3 tests/test_v67p.py   (desde /home/claude/pub)."""
import ast, importlib.util, os, re, subprocess, sys, tempfile
from pathlib import Path
from types import SimpleNamespace

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True


def cargar(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


g = cargar("gen67p", GEN / "gen_ingestas.py")
RES = []
os.chdir(tempfile.gettempdir())


def check(nombre, cond, detalle=""):
    RES.append(bool(cond))
    print(("PASS" if cond else "FAIL"), nombre, ("" if cond else f"-> {detalle}"))


CONST = ("SISTEMA_NOMBRE", "NOMBRES_ANTERIORES", "PRUEBA_MINUTOS_ANTES", "PRUEBA_SCHEDULING")


def snap():
    return {k: getattr(g, k) for k in CONST}


def restaurar(s):
    for k, v in s.items():
        setattr(g, k, v)


BASE = snap()


# ------------------------------------------------------------------ fixtures ficticios
def yaml_jdbc():
    return {"source": {"system": "zzz", "address": "{JDBC_ZZZ}"},
            "gcp": {"composer": {"extraction": {"scheduling": "35 06 * * *"}}, "gcs": {"ln": {"regex": ".*zzz_t1.*\\.csv$"}},
                    "bigquery": {"raw": {"raw_table": "t1"}, "trf_steps": [{"dbt_model": "zzz_t1_hist"}]}},
            "extractor": {"env": [{"key": "source.query_string", "value": "SELECT a FROM {ZZZ_OWNER_DB}.T1"},
                                  {"key": "source.datasource.username", "value": "{USER_ZZZ_CREDENTIALS}"}]}}


def yaml_cipher():
    return {"source": {"system": "zzz"},
            "gcp": {"composer": {"extraction": {"scheduling": "35 06 * * *"}}, "gcs": {"ln": {"regex": ".*zzz_t1.*\\.avro$"}},
                    "bigquery": {"raw": {"raw_table": "t1"}, "trf_steps": [{"dbt_model": "zzz_t1_hist"}]}},
            "extractor": {"type": "cipher", "host": "{ZZZ_HOST}", "query_string": "SELECT a FROM {ZZZ_OWNER_DB}.T1", "columns": "A"}}


def fila(extractor="jdbc", tec="oracle", sched="30 05 * * *", tabla="t1", sistema="zzz"):
    return {"sistema": sistema, "tabla": tabla, "extractor": extractor, "tecnologia": tec, "scheduling": sched}


def primera_linea(p):
    return Path(p).read_text(encoding="utf-8").splitlines()[0]


# ------------------------------------------------------------------ 1. cron_prueba
EJ = {"15 06 * * *", "15 7 * * *", "30 05 * * *", "30 6 * * *", "30 7 * * *", "35 10 * * *", "40 06 * * *", "45 6 * * *"}
check("1a cron_prueba ejemplo obligatorio -> '0 5 * * *'", g.cron_prueba(EJ, 30) == "0 5 * * *", g.cron_prueba(EJ, 30))
check("1b cron_prueba minutos por defecto (30)", g.cron_prueba(EJ) == "0 5 * * *")
check("1c cruce de medianoche 10 0 -> 40 23", g.cron_prueba({"10 0 * * *"}, 30) == "40 23 * * *", g.cron_prueba({"10 0 * * *"}, 30))
check("1d sin ceros a la izquierda ('05 05' -45)", g.cron_prueba({"05 05 * * *"}, 45) == "20 4 * * *", g.cron_prueba({"05 05 * * *"}, 45))
check("1e ninguno parseable -> ''", g.cron_prueba({"*/5 * * * *", "0 9 * * 1", "", None, "30 5 1 * *", "61 5 * * *", "5 25 * * *", "a b * * *"}) == "")
check("1f conjunto vacío -> ''", g.cron_prueba([]) == "")
check("1g ignora los no parseables y toma el más temprano",
      g.cron_prueba({"*/5 * * * *", "0 9 * * *", "20 8 * * *"}, 30) == "50 7 * * *", g.cron_prueba({"*/5 * * * *", "0 9 * * *", "20 8 * * *"}, 30))
g.PRUEBA_SCHEDULING = "15 3 * * *"
check("1h PRUEBA_SCHEDULING fuerza el cron", g.cron_prueba(EJ, 30) == "15 3 * * *" and g.cron_prueba([]) == "15 3 * * *")
g.PRUEBA_SCHEDULING = ""
g.PRUEBA_MINUTOS_ANTES = 60
check("1i PRUEBA_MINUTOS_ANTES por defecto configurable", g.cron_prueba({"30 05 * * *"}) == "30 4 * * *", g.cron_prueba({"30 05 * * *"}))
restaurar(BASE)


# ------------------------------------------------------------------ 2. yaml_prueba + escritura
def info_prueba(tmp, extractor="jdbc", tec="oracle", estado="LISTO", maestra="zzz", scheds=("30 05 * * *",), a_extra=None, **kw):
    out_root = Path(tmp) / "out"
    out_root.mkdir(parents=True, exist_ok=True)
    a = SimpleNamespace(sin_prueba=False, artifacts=Path(tmp) / "art")
    cands = [(fila(extractor, tec, s, f"t{i}", maestra), yaml_jdbc() if extractor == "jdbc" else yaml_cipher())
             for i, s in enumerate(scheds, 1)]
    resumen = [{"tabla": f"{c[0]['sistema']}_{c[0]['tabla']}", "estado": estado if i == 0 else "BORRADOR"} for i, c in enumerate(cands)]
    info = g.escribir_prueba(a, maestra, out_root, cands, resumen, kw.get("editados"), kw.get("manifiesto"))
    return a, out_root, cands, resumen, info


with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info = info_prueba(tmp, "jdbc", "oracle", scheds=EJ)
    ruta = out_root / "artifacts/co/data_source/zzz/all_tables/zzz_all_tables.yaml"
    check("2a ruta en el árbol principal artifacts/co/data_source/<nom>/all_tables/", ruta.is_file() and info["ruta"] == "artifacts/co/data_source/zzz/all_tables/zzz_all_tables.yaml", info.get("ruta"))
    check("2b no existe el árbol viejo prueba_conexion/", not (out_root / "prueba_conexion").exists())
    txt = ruta.read_text(encoding="utf-8")
    l1 = txt.splitlines()[0]
    check("2c primera línea con dl2-gen y prueba-conexion", g.MARCA in l1 and "prueba-conexion" in l1 and l1.startswith("# "), l1)
    d = g.load_refyaml(txt)
    check("2d regex n/a.*\\/.*.csv$", g.get(d, "gcp.gcs.ln.regex") == r"n/a.*\/.*.csv$", g.get(d, "gcp.gcs.ln.regex"))
    check("2e raw_table y raw_schema 'na'", g.get(d, "gcp.bigquery.raw.raw_table") == "na" and g.get(d, "gcp.bigquery.raw.raw_schema") == "na")
    check("2f trf_steps [{dbt_model: na}]", g.get(d, "gcp.bigquery.trf_steps") == [{"dbt_model": "na"}])
    check("2g scheduling = calculado ('0 5 * * *')", g.get(d, "gcp.composer.extraction.scheduling") == "0 5 * * *" and info["scheduling"] == "0 5 * * *", info["scheduling"])
    check("2h consulta jdbc/oracle en extractor.env#source.query_string",
          "FROM all_tables t" in str(g.get_ref(d, "extractor.env#source.query_string")) and "days_without_analyzing" in str(g.get_ref(d, "extractor.env#source.query_string")))
    check("2i conserva conexión y secreto", g.get(d, "source.address") == "{JDBC_ZZZ}" and g.get_ref(d, "extractor.env#source.datasource.username") == "{USER_ZZZ_CREDENTIALS}")
    check("2j info: base = primera tabla (ninguna LISTO salvo la 1ª según resumen)", info["estado"] == "generada" and info["tabla"] in {f"zzz_t{i}" for i in range(1, 9)})
    check("2k copiar_prueba_conexion.sh no se genera y retirar sí", not (out_root / "copiar_prueba_conexion.sh").exists() and (out_root / "retirar_prueba_conexion.sh").is_file())
    check("2l info: scheduling derivado de la extracción más temprana",
          info["primera"] == "30 05 * * *" and info["minutos_antes"] == 30 and not info["forzado"], info)

with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info = info_prueba(tmp, "cipher", "sqlserver")
    d = g.load_refyaml((out_root / info["ruta"]).read_text(encoding="utf-8"))
    check("2m cipher/sqlserver: query y columnas del motor", g.get(d, "extractor.query_string") == g.PRUEBA_SQL["sqlserver"][0]
          and g.get(d, "extractor.columns") == "TABLE_SCHEMA,TABLE_NAME" and info["columnas"] == "TABLE_SCHEMA,TABLE_NAME")
    check("2n cipher: conserva extractor.type y host", g.get(d, "extractor.type") == "cipher" and g.get(d, "extractor.host") == "{ZZZ_HOST}")
    check("2o cipher: regex y scheduling", g.get(d, "gcp.gcs.ln.regex") == r"n/a.*\/.*.csv$" and g.get(d, "gcp.composer.extraction.scheduling") == "0 5 * * *")

with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info = info_prueba(tmp, "jdbc", "db2")
    d = g.load_refyaml((out_root / info["ruta"]).read_text(encoding="utf-8"))
    check("2p jdbc/db2: consulta SYSCAT", "SYSCAT.TABLES" in g.get_ref(d, "extractor.env#source.query_string"))
with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info = info_prueba(tmp, "jdbc", "archivo")
    check("2q tecnología desconocida: consulta Oracle + aviso", info["aviso"] and "all_tables" in info["consulta"].lower(), info["aviso"])

# sistema con nombre DL 2.0 distinto del código: usa el nombre
with tempfile.TemporaryDirectory() as tmp:
    g.SISTEMA_NOMBRE = {"zzz": "zzzx"}
    a, out_root, cands, resumen, info = info_prueba(tmp, "jdbc", "oracle", maestra="zzz")
    g.SISTEMA_NOMBRE = BASE["SISTEMA_NOMBRE"]
    check("2r código zzz -> ruta con el nombre DL 2.0 (zzzx)", info["ruta"] == "artifacts/co/data_source/zzzx/all_tables/zzzx_all_tables.yaml"
          and info["dag"] == g.PREFIJO_DAG + "zzzx_all_tables-extraction", info["ruta"])

# manifiesto y edición manual
with tempfile.TemporaryDirectory() as tmp:
    man = {}
    a, out_root, cands, resumen, info = info_prueba(tmp, manifiesto=man)
    check("2s hash de la prueba registrado en el manifiesto", info["ruta"] in man and man[info["ruta"]] == g.sha((out_root / info["ruta"]).read_text(encoding="utf-8")), list(man))
    editado = "# dl2-gen: v1 | prueba-conexion | editado a mano\nfoo: bar\n"
    with tempfile.TemporaryDirectory() as tmp2:
        man2 = {}
        a, out_root, cands, resumen, info = info_prueba(tmp2, editados={"artifacts/co/data_source/zzz/all_tables/zzz_all_tables.yaml": editado}, manifiesto=man2)
        check("2t edición manual en out/ se conserva y se informa", (out_root / info["ruta"]).read_text(encoding="utf-8") == editado and info["editado"],
              (out_root / info["ruta"]).read_text(encoding="utf-8")[:60])
        check("2u el manifiesto lleva el hash de lo generado (no el de lo editado)", man2[info["ruta"]] != g.sha(editado))

# base: primera LISTO / si ninguna, la primera
with tempfile.TemporaryDirectory() as tmp:
    out_root = Path(tmp) / "out"; out_root.mkdir()
    a = SimpleNamespace(sin_prueba=False, artifacts=Path(tmp) / "art")
    cands = [(fila(tabla="t1", sched="40 06 * * *"), yaml_jdbc()), (fila(tabla="t2", sched="10 07 * * *"), yaml_jdbc()), (fila(tabla="t3", sched="20 08 * * *"), yaml_jdbc())]
    r1 = [{"tabla": "zzz_t1", "estado": "BORRADOR"}, {"tabla": "zzz_t2", "estado": "LISTO"}, {"tabla": "zzz_t3", "estado": "LISTO"}]
    i1 = g.escribir_prueba(a, "zzz", out_root, cands, r1)
    check("2v base = primera tabla LISTO de la lista (t2), no la primera con YAML", i1["tabla"] == "zzz_t2" and i1["est_tabla"] == "LISTO" and i1["en_copia"], i1["tabla"])
    check("2w el schedule sale de TODAS las tablas con YAML (también las BORRADOR): 06:40 -> 06:10", i1["scheduling"] == "10 6 * * *", i1["scheduling"])
    r2 = [{"tabla": "zzz_t1", "estado": "BORRADOR"}, {"tabla": "zzz_t2", "estado": "BORRADOR"}, {"tabla": "zzz_t3", "estado": "SIN FUENTE"}]
    i2 = g.escribir_prueba(a, "zzz", out_root, cands, r2)
    check("2x ninguna LISTO -> la primera con YAML y no va en la copia", i2["tabla"] == "zzz_t1" and not i2["en_copia"], i2["tabla"])
    a.sin_prueba = True
    (out_root / "copiar_prueba_conexion.sh").write_text("viejo")
    i3 = g.escribir_prueba(a, "zzz", out_root, cands, r1)
    check("2y --sin-prueba: 'omitida' y se borra el copiar_prueba_conexion.sh viejo", i3 == {"estado": "omitida"} and not (out_root / "copiar_prueba_conexion.sh").exists())
    a.sin_prueba = False
    i4 = g.escribir_prueba(a, "zzz", out_root, [], r1)
    check("2z sin YAML: 'sin_yaml'", i4 == {"estado": "sin_yaml"})

# schedule sin horarios simples: '' con aviso en ESTADO
with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info = info_prueba(tmp, scheds=("*/10 * * * *",))
    sec = "\n".join(g.seccion_prueba("zzz", info))
    d = g.load_refyaml((out_root / info["ruta"]).read_text(encoding="utf-8"))
    check("2aa sin schedule parseable: scheduling '' y aviso 'definir el horario'", info["scheduling"] == "" and g.get(d, "gcp.composer.extraction.scheduling") == "" and "definir el horario" in sec, info["scheduling"])


# ------------------------------------------------------------------ 3. escribir_copia
def git_init(p, rama="feature/x"):
    Path(p).mkdir(parents=True, exist_ok=True)
    subprocess.run(["git", "init", "-q", "-b", rama, str(p)], check=True)


def preparar_copia(tmp, estado_base, rama_art="feature/x", rama_mod="feature/x"):
    root = Path(tmp)
    art, mod, out_root = root / "art", root / "mod", root / "o" / "zzz" / "out"
    git_init(art, rama_art); git_init(mod, rama_mod)
    out_root.mkdir(parents=True)
    tabla = out_root / "artifacts/co/data_source/zzz/t1"
    tabla.mkdir(parents=True)
    (tabla / "zzz_t1.yaml").write_text("# dl2-gen: v1 | x\nt1: 1\n")
    (out_root / "artifacts/co").mkdir(parents=True, exist_ok=True)
    (out_root / "artifacts/co/variables.yaml").write_text("v: 1\n")
    a = SimpleNamespace(sin_prueba=False, artifacts=art, models=mod)
    cands = [(fila(tabla="t1"), yaml_jdbc())]
    resumen = [{"tabla": "zzz_t1", "estado": estado_base, "archivos": ["artifacts/co/data_source/zzz/t1/zzz_t1.yaml"]}]
    info = g.escribir_prueba(a, "zzz", out_root, cands, resumen)
    g.escribir_copia(a, "zzz", out_root, resumen, info)
    return a, art, mod, out_root, info


def correr(script, **env):
    e = dict(os.environ); e.update(env)
    return subprocess.run(["bash", str(script)], capture_output=True, text=True, env=e)


with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = preparar_copia(tmp, "LISTO")
    sh = (out_root / "copiar_a_repos.sh").read_text(encoding="utf-8")
    check("3a base LISTO: el .sh copia all_tables", "all_tables/zzz_all_tables.yaml" in sh and 'cpx "artifacts/co/data_source/zzz/all_tables/zzz_all_tables.yaml"' in sh)
    check("3b base LISTO: guarda de marca (dl2-gen + prueba-conexion)", "*dl2-gen*prueba-conexion*" in sh and "no se pisa" in sh)
    check("3c ya no se excluye prueba_conexion/ ni se copia de ese árbol", "prueba_conexion/" not in sh)
    check("3d echo final cuenta la prueba", "1 de prueba de conexión" in sh and "Copiados 1 archivos de 1 tablas LISTO" in sh, sh.splitlines()[-1][:160])
    # destino ausente: se copia
    r = correr(out_root / "copiar_a_repos.sh")
    dst = art / "co/data_source/zzz/all_tables/zzz_all_tables.yaml"
    check("3e bash: destino ausente -> se copia la prueba y las tablas", r.returncode == 0 and dst.is_file() and (art / "co/data_source/zzz/t1/zzz_t1.yaml").is_file(), r.stderr + r.stdout)
    # destino con marca: se pisa
    dst.write_text("# dl2-gen: v1 | prueba-conexion | viejo\nviejo: 1\n")
    r = correr(out_root / "copiar_a_repos.sh")
    check("3f bash: destino CON marca -> se pisa", r.returncode == 0 and "viejo" not in dst.read_text() and "AVISO" not in r.stdout, r.stdout)
    # destino sin marca: no se pisa
    dst.write_text("# manual\npropio: 1\n")
    r = correr(out_root / "copiar_a_repos.sh")
    check("3g bash: destino SIN marca -> no se pisa, AVISO y sigue", r.returncode == 0 and dst.read_text() == "# manual\npropio: 1\n" and "AVISO" in r.stdout
          and (mod.parent / "art/co/variables.yaml").is_file(), r.stdout + r.stderr)
    # marca solo en una parte: no basta
    dst.write_text("# dl2-gen: v1 | otra cosa\nx: 1\n")
    r = correr(out_root / "copiar_a_repos.sh")
    check("3h bash: marca dl2-gen sin prueba-conexion -> no se pisa", dst.read_text().startswith("# dl2-gen: v1 | otra cosa") and "AVISO" in r.stdout)
    # los otros archivos sí se copian cuando la prueba no se pisa
    check("3i bash: lo demás (tabla, variables) se copia aunque la prueba no se pise", (art / "co/variables.yaml").is_file())

with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = preparar_copia(tmp, "LISTO", rama_art=g.ENV_DEV)
    r = correr(out_root / "copiar_a_repos.sh")
    check("3j rama protegida (env_dev): el script se niega", r.returncode != 0 and "ERROR" in r.stdout and not (art / "co").exists(), r.stdout)
with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = preparar_copia(tmp, "LISTO", rama_mod=g.ENV_PRD)
    r = correr(out_root / "copiar_a_repos.sh")
    check("3k rama protegida (env_prd) en data-models: el script se niega", r.returncode != 0 and "ERROR" in r.stdout)

with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = preparar_copia(tmp, "BORRADOR")
    sh = (out_root / "copiar_a_repos.sh").read_text(encoding="utf-8")
    check("3l base BORRADOR: el .sh NO copia all_tables", "all_tables" not in sh and not info["en_copia"], sh[:200])
    check("3m base BORRADOR: ESTADO lo dice (no va en copiar_a_repos.sh)", "no (la tabla base" in "\n".join(g.seccion_prueba("zzz", info)))

# retirar_prueba_conexion.sh
with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = preparar_copia(tmp, "LISTO")
    ret = (out_root / "retirar_prueba_conexion.sh").read_text(encoding="utf-8")
    check("3n retirar: dice permanente y no menciona test/ ni 'nunca a'", "PERMANENTE" in ret and "test/" not in ret and not re.search(r"(?i)nunca a ", ret), ret[:300])
    correr(out_root / "copiar_a_repos.sh")
    dst = art / "co/data_source/zzz/all_tables/zzz_all_tables.yaml"
    subprocess.run(["git", "-C", str(art), "add", "."], check=True)
    subprocess.run(["git", "-C", str(art), "-c", "user.name=t", "-c", "user.email=t@t.t", "commit", "-qm", "x"], check=True)
    r = correr(out_root / "retirar_prueba_conexion.sh")
    check("3o retirar: git rm de la prueba generada", r.returncode == 0 and not dst.exists() and "Retirado" in r.stdout, r.stdout + r.stderr)


# ------------------------------------------------------------------ 4. index_dl2
with tempfile.TemporaryDirectory() as tmp:
    base = Path(tmp) / "co/data_source/zzz"
    (base / "all_tables").mkdir(parents=True); (base / "tabla1").mkdir(parents=True)
    (base / "all_tables/zzz_all_tables.yaml").write_text("# dl2-gen: v1 | prueba-conexion | x\nsource:\n  address: '{JDBC_ZZZ}'\ngcp:\n  bigquery:\n    raw:\n      raw_table: na\n")
    (base / "tabla1/zzz_tabla1.yaml").write_text("source:\n  address: '{JDBC_ZZZ}'\ngcp:\n  bigquery:\n    raw:\n      raw_table: tabla1\n")
    idx, infos = g.index_dl2(Path(tmp), {})
    check("4a all_tables no aparece en infos", [i["tabla"] for i in infos] == ["tabla1"], [i["tabla"] for i in infos])
    check("4b all_tables no aparece en el índice (raw_table 'na')", "NA" not in idx and "TABLA1" in idx, list(idx))
    conv = g.convencion(infos)
    check("4c convencion no incluye la prueba", all("all_tables" not in v for v in conv.values()) and conv.get("source.address") == "{JDBC_<SIS>}", conv)
    # all_tables primero alfabéticamente en otro sistema: no es tabla hermana
    (Path(tmp) / "co/data_source/aaa/all_tables").mkdir(parents=True)
    (Path(tmp) / "co/data_source/aaa/all_tables/aaa_all_tables.yaml").write_text("source:\n  address: '{JDBC_AAA}'\n")
    idx, infos = g.index_dl2(Path(tmp), {})
    check("4d en otro sistema (all_tables único) no hay infos de ese sistema", {i["sistema"] for i in infos} == {"zzz"})


# ------------------------------------------------------------------ 5. cargar_cliente (fusión de prueba_conexion)
with tempfile.TemporaryDirectory() as tmp:
    p = Path(tmp) / "cliente.yaml"
    orig = g.CLIENTE_YAML
    g.CLIENTE_YAML = p
    try:
        D = g.CLIENTE_DEFECTO["prueba_conexion"]
        check("5a CLIENTE_DEFECTO.prueba_conexion = {minutos_antes: 30, scheduling: ''}", D == {"minutos_antes": 30, "scheduling": ""}, D)
        p.write_text("prueba_conexion: {minutos_antes: 45}\n")
        cfg = g.cargar_cliente()
        check("5b solo minutos_antes: scheduling por defecto conservado", cfg["prueba_conexion"] == {"minutos_antes": 45, "scheduling": ""}, cfg["prueba_conexion"])
        p.write_text("prueba_conexion: {scheduling: '5 4 * * *'}\n")
        cfg = g.cargar_cliente()
        check("5c solo scheduling: minutos_antes por defecto conservado", cfg["prueba_conexion"] == {"minutos_antes": 30, "scheduling": "5 4 * * *"}, cfg["prueba_conexion"])
        p.write_text("prueba_conexion: {minutos_antes: 10, scheduling: '1 2 * * *'}\n")
        check("5d ambos", g.cargar_cliente()["prueba_conexion"] == {"minutos_antes": 10, "scheduling": "1 2 * * *"})
        p.write_text("prefijo_dag: yy_\n")
        cfg = g.cargar_cliente()
        check("5e sin la llave: defaults (y el resto de llaves se aplica)", cfg["prueba_conexion"] == D and cfg["prefijo_dag"] == "yy_", cfg["prueba_conexion"])
        check("5f el default de CLIENTE_DEFECTO no se muta", g.CLIENTE_DEFECTO["prueba_conexion"] == {"minutos_antes": 30, "scheduling": ""})
        p.write_text("prueba_conexion:\n")
        check("5g llave vacía (null): defaults", g.cargar_cliente()["prueba_conexion"] == D)
        p.write_text("llave_ajena: 1\n")
        check("5h llaves desconocidas se ignoran (comportamiento v6.6)", "llave_ajena" not in g.cargar_cliente())
    finally:
        g.CLIENTE_YAML = orig
check("5i constantes derivadas: PRUEBA_MINUTOS_ANTES=30, PRUEBA_SCHEDULING=''", (g.PRUEBA_MINUTOS_ANTES, g.PRUEBA_SCHEDULING) == (30, "") and isinstance(g.PRUEBA_MINUTOS_ANTES, int))
check("5j VERSION 6.12.3", g.VERSION == "6.12.3")


# ------------------------------------------------------------------ 6. seccion_prueba
def texto_seccion(info):
    return "\n".join(g.seccion_prueba("zzz", info))


textos = {}
with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info_l = info_prueba(tmp, estado="LISTO", scheds=("30 05 * * *", "35 06 * * *"))
    textos["generada_copia_si"] = texto_seccion(info_l)
with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info_b = info_prueba(tmp, estado="BORRADOR", extractor="cipher")
    textos["generada_copia_no"] = texto_seccion(info_b)
textos["omitida"] = texto_seccion({"estado": "omitida"})
textos["sin_yaml"] = texto_seccion({"estado": "sin_yaml"})
textos["sin_info"] = texto_seccion(None)
for k, t in textos.items():
    mal = [x for x in ("test/", "nunca a prd", "Nunca a", "nunca a ", "copiar_prueba_conexion") if x in t]
    check(f"6 [{k}] no menciona test/ ni 'nunca a prd'", not mal, mal)
tl, tb = textos["generada_copia_si"], textos["generada_copia_no"]
check("6a generada: archivo en out/ y ruta destino en el repo", "out/zzz/out/artifacts/co/data_source/zzz/all_tables/zzz_all_tables.yaml" in tl
      and "co/data_source/zzz/all_tables/zzz_all_tables.yaml" in tl)
check("6b generada: tabla base y estado, variante, tecnología, consulta", "`zzz_t1` (LISTO)" in tl and "variante jdbc" in tl and "tecnología oracle" in tl and "all_tables" in tl.lower())
check("6c generada: scheduling calculado y de qué se derivó", "`0 5 * * *` (30 min antes de la primera extracción del sistema, 30 05 * * * UTC)" in tl, tl)
check("6d generada: DAG esperado", "`xx_zzz_all_tables-extraction`" in tl)
check("6e generada: permanente en dev y prd; va en copiar_a_repos.sh: sí", "permanente en dev y prd" in tl and "En `copiar_a_repos.sh`: sí" in tl)
check("6f generada BORRADOR: copiar_a_repos.sh: no y por qué", "En `copiar_a_repos.sh`: no (la tabla base `zzz_t1` está en BORRADOR" in tb, tb)
check("6g validación: llega CSV (avro si cipher); causas si no llega", "el CSV de `zzz_all_tables`" in tl and "el avro de `zzz_all_tables`" in tb
      and "conectividad, lista blanca, secreto, cuenta de servicio o bucket" in tl)
check("6h nota: DAG en verde aunque no llegue el archivo; alerta pendiente", "queda en verde aunque no llegue el archivo" in tl and "alerta por archivo faltante está pendiente" in tl)
check("6i omitida y sin_yaml se mantienen", "Omitida (`--sin-prueba`)" in textos["omitida"] and "No se generó" in textos["sin_yaml"])
estado_md = []
with tempfile.TemporaryDirectory() as tmp:
    R = {"estado": Path(tmp) / "ESTADO.md"}
    g.escribir_estado("zzz", R, [{"tabla": "zzz_t1", "estado": "LISTO", "pend": [], "extra": []}], {}, {g.ENV_DEV: {}, g.ENV_PRD: {}}, [], [], {}, (), None, info_l)
    md = R["estado"].read_text(encoding="utf-8")
check("6j ESTADO completo: el punto de copiar_a_repos.sh menciona la prueba de conexión", "copiar_a_repos.sh` (solo tablas LISTO, la prueba de conexión" in md and "gen_ingestas v6.12.3" in md)
check("6k ESTADO completo: sin test/ ni 'nunca a prd'", "test/" not in md and "nunca a prd" not in md.lower())
check("6l párrafo known_debt exacto", "Pruebas de calidad (artifacts): `structure` exige que `raw_schema` apunte a un JSON y la prueba lleva `na`. Mientras la prueba no tenga excepción propia, registrar en `ci/checks/known_debt.txt` la línea `file:co/data_source/zzz/all_tables/zzz_all_tables.yaml` (con ticket), en el mismo fin de línea del archivo." in tl, tl)
check("6m known_debt en generada con copia no (BORRADOR) también", "ci/checks/known_debt.txt" in tb)
check("6n ramas en textos: sin literales co-dev/co-prd", all("co-dev" not in t and "co-prd" not in t for t in textos.values()) and "co-dev" not in md)
check("6o cron configurable nombrado en cliente.yaml", "prueba_conexion.scheduling" in "\n".join(g.seccion_prueba("zzz", dict(info_l, scheduling="", primera=""))) )
g.PRUEBA_SCHEDULING = "9 9 * * *"
with tempfile.TemporaryDirectory() as tmp:
    a, out_root, cands, resumen, info_f = info_prueba(tmp)
tf = texto_seccion(info_f)
g.PRUEBA_SCHEDULING = ""
check("6p scheduling forzado: texto 'fijado por configuración' y `prueba_conexion.scheduling`", info_f["forzado"] and "`9 9 * * *` (fijado por configuración: `prueba_conexion.scheduling`" in tf, tf)


# ------------------------------------------------------------------ 7. grep en gen_ingestas.py
src = (GEN / "gen_ingestas.py").read_text(encoding="utf-8")
old = (GEN / "gen_v66p.py").read_text(encoding="utf-8")
lineas_cp = [(i, l) for i, l in enumerate(src.splitlines(), 1) if "copiar_prueba_conexion.sh" in l]
check("7a copiar_prueba_conexion.sh solo aparece en el borrado del archivo viejo", len(lineas_cp) == 1 and "unlink" in lineas_cp[0][1], lineas_cp)
check("7b PRUEBA_RAMA no existe", "PRUEBA_RAMA" not in src)
check("7c no queda la exclusión prueba_conexion/ en escribir_copia", 'startswith("prueba_conexion/")' not in src)
check("7d no queda 'test/' en el generador", "test/" not in src, [l for l in src.splitlines() if "test/" in l][:3])
def cuenta(txt, pat):
    return sum(1 for l in txt.splitlines() if re.search(pat, l, re.I))
check("7e líneas con sz|sz2 == 4 (igual que v6.6)", cuenta(src, "sz|sz2") == 4 == cuenta(old, "sz|sz2"), cuenta(src, "sz|sz2"))
for pat in ("falabella", "bfa", "datope", "dataopco", "co-prd", "co-dev"):
    check(f"7f '{pat}': conteo de líneas no aumenta ({cuenta(old, pat)} -> {cuenta(src, pat)})", cuenta(src, pat) <= cuenta(old, pat))
check("7g compila", subprocess.run([sys.executable, "-m", "py_compile", str(GEN / "gen_ingestas.py")], capture_output=True).returncode == 0)
check("7h cargar_cliente y CLIENTE_DEFECTO: archivo sigue siendo obligatorio en __main__", "Falta" in src and "cliente.yaml" in src)
check("7i prueba_conexion en el docstring del módulo y sin copiar_prueba_conexion.sh en él", "copiar_prueba_conexion" not in src.split('"""')[1])

# __main__ sin in/cliente.yaml sigue saliendo con el mensaje
with tempfile.TemporaryDirectory() as tmp:
    import shutil
    shutil.copy(GEN / "gen_ingestas.py", Path(tmp) / "gen_ingestas.py")
    r = subprocess.run([sys.executable, str(Path(tmp) / "gen_ingestas.py")], capture_output=True, text=True, cwd=tmp)
    check("7j __main__ sin in/cliente.yaml: sale con 'Falta in/cliente.yaml'", r.returncode != 0 and "Falta in/cliente.yaml" in (r.stdout + r.stderr), (r.returncode, r.stdout[-200:], r.stderr[-200:]))


# ------------------------------------------------------------------ 8. regresión AST contra v6.6 publicable
v66 = ast.parse(old)
v67 = ast.parse(src)


def tops(tree, txt):
    out = {}
    for n in tree.body:
        if isinstance(n, (ast.FunctionDef, ast.ClassDef)):
            out[n.name] = ast.dump(n)
        elif isinstance(n, (ast.Assign, ast.AugAssign)):
            tg = ", ".join(ast.unparse(t) for t in (n.targets if isinstance(n, ast.Assign) else [n.target]))
            out["=" + tg] = ast.dump(n)
        elif isinstance(n, ast.If):
            out["if __main__"] = ast.dump(n)
    return out


T66, T67 = tops(v66, old), tops(v67, src)
cambiadas = sorted(k for k in T66 if k in T67 and T66[k] != T67[k])
quitadas = sorted(k for k in T66 if k not in T67)
nuevas = sorted(k for k in T67 if k not in T66)
print("  modificadas:", cambiadas)
print("  quitadas:", quitadas)
print("  nuevas:", nuevas)
PERMITIDAS = {"checks_dominio", "resolver_dominio", "ddl_tipo", "escribir_fuentes", "_sql_partes", "paso_conexiones", "resolver", "cmd_scan", "index_dl2", "paso_render", "escribir_estado", "yaml_prueba", "escribir_scripts_prueba", "escribir_prueba", "seccion_prueba", "escribir_copia",
              "procesar", "=(VERSION, GEN, MARCA)", "=CLIENTE_DEFECTO", "cargar_cliente",
              # v6.8 (G1, G3, G7, G8, H1)
              "campos_conn", "model_schema", "render_table", "fusionar_variables", "verificar_fusion", "if __main__",
              # v6.10 (G21: archivo de Gobierno y estados pendiente | dev | aprobado)
              "=ESTADOS_GOB", "estado_gob", "con_gobierno", "importar_escalamiento",
              # v6.11 (G22 filtro, G24 dominio nuevo, prueba vigente, aviso de la lista)
              "=TABLAS", "=NUEVAS_CARGA", "escribir_dbt_vars", "=PRUEBA_SQL", "preparar_sistema", "_cambian",
              # v6.12 (G25 fuentes, respaldo de ediciones)
              "fusionar_fuentes", "leer_ediciones", "index_v1"}
check("8a solo cambian las zonas previstas", set(cambiadas) <= PERMITIDAS, set(cambiadas) - PERMITIDAS)
check("8b solo se quita la tupla de PRUEBA_TAG/PRUEBA_RAMA", set(quitadas) <= {"=(PRUEBA_TAG, PRUEBA_RAMA)"}, quitadas)
check("8c lo nuevo es lo previsto", set(nuevas) <= {"_hm", "primera_extraccion", "cron_prueba", "_prueba_en_copia", "=PRUEBA_MINUTOS_ANTES",
                                                     "=PRUEBA_SCHEDULING", "=PRUEBA_TAG",
                                                     "_quita", "=SECCION_SIS", "=CAB_SIS", "llaves_generadas", "=ALIAS_LISTA", "secretos_cipher", "dominio_declarado",
                                                     "=OCI_VIEJO", "=MARCA_PROPUESTA", "=SECRETOS_CIPHER", "subgrupos_sistema", "_colapsa",
                                                     "leer_lista", "_seccion_sis", "ubicar_sistema",
                                                     "=LISTOS", "=GOB_MARCA", "=GOB_RESP", "=GOB_CAMPOS", "leer_gobierno", "tag_de_gobierno",
                                                     "_obs", "aplicar_gobierno", "aprendidas",
                                                     "=PRUEBA_ORACLE", "partes_sql", "consulta_dl2", "agregar_dominios_dbt", "=AVISOS_LISTA", "=SIS_ACTUAL",
                                                     "=RESPALDO", "=CONSERVAR_DESPLEGADO", "=_LS", "hojas", "modelos_rama", "git_texto", "git_blob",
                                                     "ingesta_desplegada", "conservar_desplegado", "respaldar_ediciones", "esquema_fuente",
                                                     "quitar_tablas_fuente", "escribir_dev_merge"}, set(nuevas))
sin_cambio = [k for k in T66 if k not in PERMITIDAS and k not in quitadas]
check("8d toda otra función/asignación de v6.6 es idéntica (ast.dump) en v6.7", all(T66[k] == T67[k] for k in sin_cambio),
      [k for k in sin_cambio if T66[k] != T67[k]])
check(f"8e se compararon {len(sin_cambio)} nodos intactos", len(sin_cambio) > 150, len(sin_cambio))
d_idx = [l for l in src.split("def index_dl2")[1].split("\ndef ")[0].splitlines() if l not in old.split("def index_dl2")[1].split("\ndef ")[0].splitlines()]
check("8f index_dl2: solo se agrega el skip de all_tables", len(d_idx) == 2 and "all_tables" in d_idx[0] and "continue" in d_idx[1], d_idx)

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
sys.exit(0 if all(RES) else 1)
