#!/usr/bin/env python3
"""Pruebas de gen_ingestas v6.10: archivo de Gobierno (hoja Metadata Data en CSV), estados pendiente | dev | aprobado,
migración única de `aprobado` del equipo a `dev`, aprendizaje entre sistemas y LISTO PRD. Todo ficticio.
Uso: python3 tests/test_v610.py   (desde /home/claude/pub)."""
import contextlib, csv, importlib.util, io, json, sys, tempfile
from collections import defaultdict
from pathlib import Path
from types import SimpleNamespace

GEN = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("gen610", GEN / "gen_ingestas.py")
g = importlib.util.module_from_spec(spec)
spec.loader.exec_module(g)
RES = []


def check(n, c, d=""):
    RES.append(bool(c))
    print(("PASS" if c else "FAIL"), n, "" if c else f"-> {d}")


CAT = ("nomenclatura;policy_tag;clasificacion;ejemplos_de_campos;palabras_clave;no_clasificar_aqui\n"
       "PT_IU_OTHERS;Others;Uso Interno;;;\n"
       "PT_SC_ACCOUNT_NUMBERS;Account Numbers;Confidencial Sensible;numero_cuenta;cuenta;\n"
       "PT_SC_BALANCE;Balance;Confidencial Sensible;saldo;saldo;\n"
       "PT_SC_DATE;Date (DD-MM-YYYY);Confidencial Sensible;fecha_apertura;fecha;\n")
RET = "tag_retirado;reemplazo\nPT_IU_GROUPS;PT_IU_OTHERS\n"


def catalogo(tmp):
    p = Path(tmp) / "policy_tags.csv"
    p.write_text(CAT, encoding="utf-8")
    (Path(tmp) / "policy_tags_retiradas.csv").write_text(RET, encoding="utf-8")
    with contextlib.redirect_stdout(io.StringIO()):
        return g.load_catalogo(str(p)), p


def gob_csv(path, filas, delim=","):
    """Hoja Metadata Data exportada: 3 filas de instrucciones + encabezado + datos (descripción con salto de línea)."""
    with open(path, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f, delimiter=delim)
        w.writerow(["Descripción Columna", "Nombre del dataset, no puede contener espacios", "", "", "", "", "", "Nivel"])
        w.writerow(["Responsable", "DataEngineer", "DataEngineer", "DataEngineer", "Steward", "", "Compliance", ""])
        w.writerow(["Proyecto", "Dataset", "Tabla", "Dato", "", "", "", ""])
        w.writerow(["Nombre Proyecto", "Nombre DataSet", "Nombre Tabla", "Nombre Columna", "Descripción Dato",
                    "Valores Posibles", "Normativa", "Clasificación", "Policy", "Vigencia", "Criticidad"])
        for t, c, desc, clas, pol in filas:
            w.writerow(["proj", "raw_sx", t, c, desc, "", "Reserva Bancaria", clas, pol, "", "Alta"])


# ------------------------------------------------------------------ estados
check("E1 VERSION 6.12.2", g.VERSION == "6.12.2")
check("E2 tres estados", g.ESTADOS_GOB == ("pendiente", "dev", "aprobado"), g.ESTADOS_GOB)
check("E3 valores anteriores se convierten",
      [g.estado_gob(x) for x in ("sugerido", "en revisión", "En_Revision", "aprobado", "Aprobada", "DEV", "pendiente", "otro")]
      == ["dev", "pendiente", "pendiente", "aprobado", "aprobado", "dev", "pendiente", ""])

with tempfile.TemporaryDirectory() as tmp:
    cat, _ = catalogo(tmp)
    # ------------------------------------------------------------------ nombres de Gobierno -> llave
    t = lambda n: g.tag_de_gobierno(n, cat)
    check("T1 nombre de Gobierno -> llave", t("Account Numbers") == ("PT_SC_ACCOUNT_NUMBERS", ""), t("Account Numbers"))
    check("T2 mayúsculas/espacios no importan", t("  account   numbers ")[0] == "PT_SC_ACCOUNT_NUMBERS")
    check("T3 'Date (DD-MM-YYYY)' -> PT_SC_DATE", t("Date (DD-MM-YYYY)")[0] == "PT_SC_DATE", t("Date (DD-MM-YYYY)"))
    check("T4 retirado por nombre (Groups) -> Others con nota", t("Groups")[0] == "PT_IU_OTHERS" and "retirado" in t("Groups")[1], t("Groups"))
    check("T5 nombre fuera del catálogo -> vacío con nota", t("Miscellaneous")[0] == "" and "no está en el catálogo" in t("Miscellaneous")[1])
    check("T6 llave escrita directamente", t("PT_SC_BALANCE")[0] == "PT_SC_BALANCE")
    check("T7 vacío", t("")[0] == "")

    # ------------------------------------------------------------------ lectura del archivo
    gp = Path(tmp) / "sx_gobierno.csv"
    gob_csv(gp, [("STG_SQL_TABLA1", "P_CUENTA", "Identificador de la cuenta\no del contrato.", "Confidencial Sensible", "Account Numbers"),
                 ("STG_SQL_TABLA1 ", " P_SALDO", "Saldo del cliente", "Uso Interno", "Others"),
                 ("raw_sx.STG_SQL_TABLA1", "P_X", "x", "Confidencial Sensible", "Others")])
    gob, msgs = g.leer_gobierno([gp])
    check("L1 encuentra el encabezado bajo las filas de instrucciones", len(gob) == 3 and "3 columnas" in msgs[0], (gob.keys(), msgs))
    check("L2 llave (tabla sin esquema, columna) en mayúsculas y sin espacios",
          {("STG_SQL_TABLA1", "P_CUENTA"), ("STG_SQL_TABLA1", "P_SALDO"), ("STG_SQL_TABLA1", "P_X")} == set(gob))
    check("L3 descripción multilínea en una sola línea", gob[("STG_SQL_TABLA1", "P_CUENTA")]["descripcion"] == "Identificador de la cuenta o del contrato.")
    gp2 = Path(tmp) / "otro.csv"
    gob_csv(gp2, [("T", "C", "d", "Uso Interno", "Others")], delim=";")
    check("L4 separador ';'", ("T", "C") in g.leer_gobierno([gp2])[0])
    gp3 = Path(tmp) / "malo.csv"
    gp3.write_text("a,b\n1,2\n", encoding="utf-8")
    check("L5 sin encabezado: se ignora con mensaje", g.leer_gobierno([gp3])[0] == {} and "sin fila de encabezados" in g.leer_gobierno([gp3])[1][0])

    # ------------------------------------------------------------------ aplicación sobre la fila
    old = {"policy_tag": "PT_IU_OTHERS", "estado_gobierno": "dev", "descripcion": "vieja", "observaciones": "nota del equipo"}
    r = g.aplicar_gobierno(old, gob[("STG_SQL_TABLA1", "P_CUENTA")], cat, "2026-12-14")
    check("A1 aprobado: tag, estado, responsable y fecha", r == "aprobado" and old["policy_tag"] == "PT_SC_ACCOUNT_NUMBERS"
          and old["estado_gobierno"] == "aprobado" and old["responsable"] == "Gobierno" and old["fecha_resolucion"] == "2026-12-14", old)
    check("A2 descripción de Gobierno y nota sin borrar la del equipo",
          old["descripcion"] == "Identificador de la cuenta o del contrato." and old["observaciones"].startswith("nota del equipo | Gobierno: aprobado"), old)
    obs1 = old["observaciones"]
    g.aplicar_gobierno(old, gob[("STG_SQL_TABLA1", "P_CUENTA")], cat, "2026-12-20")
    check("A3 idempotente: no repite notas ni cambia la fecha", old["fecha_resolucion"] == "2026-12-14" and old["observaciones"].count("Gobierno:") == 1, old)
    old2 = {"policy_tag": "PT_SC_BALANCE", "estado_gobierno": "dev"}
    r2 = g.aplicar_gobierno(old2, {"policy": "Others", "clasificacion": "Confidencial Sensible", "descripcion": "", "archivo": "f"}, cat, "d")
    check("A4 clasificación incoherente -> pendiente, tag intacto, motivo", r2 == "devuelto" and old2["estado_gobierno"] == "pendiente"
          and old2["policy_tag"] == "PT_SC_BALANCE" and "clasificación" in old2["observaciones"], old2)
    old3 = {"policy_tag": "PT_IU_OTHERS", "estado_gobierno": "dev"}
    check("A5 nombre fuera del catálogo -> devuelto",
          g.aplicar_gobierno(old3, {"policy": "Miscellaneous", "clasificacion": "Uso Interno", "descripcion": "", "archivo": "f"}, cat, "d") == "devuelto"
          and "Miscellaneous" in old3["observaciones"], old3)
    g.aplicar_gobierno(old2, {"policy": "Balance", "clasificacion": "Confidencial Sensible", "descripcion": "", "archivo": "f"}, cat, "d")
    check("A6 al aprobarse después, la nota de devuelto se reemplaza", "devuelto" not in old2["observaciones"]
          and old2["estado_gobierno"] == "aprobado", old2)


# ------------------------------------------------------------------ scan de punta a punta
def fixture(tmp):
    T = Path(tmp)
    (T / "art/co").mkdir(parents=True)
    (T / "art/co/variables.yaml").write_text("environments:\n- env-dev:\n    X: '1'\n- env-prd:\n    X: '1'\n")
    (T / "mod").mkdir()
    rel = T / "ing/oracle/ods/usr_stg_sql/stg_sql_tabla1"
    rel.mkdir(parents=True)
    (rel / "cookiecutter.json").write_text(json.dumps({"table_name": "USR_STG_SQL.STG_SQL_TABLA1",
                                                        "src": {"cols": "P_CUENTA, P_SALDO, P_FECHA", "query": "SELECT 1 FROM x.y"}}))
    _, catp = catalogo(T)
    ind = T / "out/sx/in"
    ind.mkdir(parents=True)
    tp = ind / "sx_tablas.csv"
    with open(tp, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["tabla_origen", "sistema_origen", "dominio", "subdominio"])
        w.writerow(["SX.stg_sql_tabla1", "SX", "x", "y"])
    a = SimpleNamespace(repos=None, artifacts=str(T / "art"), models=str(T / "mod"), ingdfw=str(T / "ing"), tablas_pos=str(tp),
                        tablas=None, catalogo=str(catp), adoptar=False)
    return T, a, ind


def scan(a):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        g.cmd_scan(a)
    return buf.getvalue()


def cols(ind):
    return {c["columna"]: c for c in g.read_csv(ind / "sx_columnas.csv")}


with tempfile.TemporaryDirectory() as tmp:
    T, a, ind = fixture(tmp)
    out1 = scan(a)
    c1 = cols(ind)
    check("S1 primera corrida: estados nuevos (dev / pendiente), nunca sugerido",
          {c["estado_gobierno"] for c in c1.values()} <= {"dev", "pendiente"} and c1, {k: c["estado_gobierno"] for k, c in c1.items()})
    check("S2 marca de migración creada", (ind / g.GOB_MARCA).exists())
    # el equipo había marcado aprobado (para dev) antes de v6.10: simular un CSV anterior sin marca
    filas = list(c1.values())
    for c in filas:
        c["estado_gobierno"], c["policy_tag"] = "aprobado", "PT_SC_DATE" if c["columna"] == "P_FECHA" else c["policy_tag"]
    g.write_csv(ind / "sx_columnas.csv", filas, g.COLUMNAS)
    (ind / g.GOB_MARCA).unlink()
    out2 = scan(a)
    c2 = cols(ind)
    check("M1 aprobado del equipo -> dev", all(c["estado_gobierno"] == "dev" for c in c2.values()), {k: c["estado_gobierno"] for k, c in c2.items()})
    check("M2 se conserva el tag que había puesto el equipo", c2["P_FECHA"]["policy_tag"] == "PT_SC_DATE", c2["P_FECHA"])
    check("M3 la consola informa la migración", "pasan a `dev`" in out2, out2[-400:])
    # archivo de Gobierno
    gob_csv(ind / "sx_gobierno.csv", [
        ("STG_SQL_TABLA1", "P_CUENTA", "Identificador de la cuenta", "Confidencial Sensible", "Account Numbers"),
        ("STG_SQL_TABLA1", "P_SALDO", "Saldo del cliente", "Confidencial Sensible", "Others"),     # incoherente
        ("STG_SQL_TABLA1", "P_FECHA", "Fecha de apertura", "Confidencial Sensible", "Date (DD-MM-YYYY)"),
        ("STG_SQL_TABLA1", "P_NO_EXISTE", "x", "Uso Interno", "Others")])
    out3 = scan(a)
    c3 = cols(ind)
    check("G1 aprobada: tag, estado, responsable y descripción de Gobierno",
          c3["P_CUENTA"]["policy_tag"] == "PT_SC_ACCOUNT_NUMBERS" and c3["P_CUENTA"]["estado_gobierno"] == "aprobado"
          and c3["P_CUENTA"]["responsable"] == "Gobierno" and c3["P_CUENTA"]["descripcion"] == "Identificador de la cuenta", c3["P_CUENTA"])
    check("G2 devuelta: pendiente con motivo en observaciones", c3["P_SALDO"]["estado_gobierno"] == "pendiente"
          and "devuelto" in c3["P_SALDO"]["observaciones"], c3["P_SALDO"])
    check("G3 consola: aprobadas, devueltas y sin columna", "2 aprobadas" in out3 and "1 devueltas" in out3
          and "STG_SQL_TABLA1.P_NO_EXISTE" in out3, out3[-500:])
    check("G4 solo se escribe columnas.csv (sin archivos de reporte nuevos)",
          sorted(p.name for p in ind.iterdir()) == sorted(["sx_tablas.csv", "sx_columnas.csv", "sx_gobierno.csv", ".estado.json",
                                                           ".pendientes_script.json", g.GOB_MARCA]), sorted(p.name for p in ind.iterdir()))
    out4 = scan(a)
    c4 = cols(ind)
    check("G5 idempotente: segunda corrida igual", c4 == c3, {k: (c4[k], c3[k]) for k in c3 if c4.get(k) != c3[k]})
    # sin el archivo, lo aprobado se mantiene
    (ind / "sx_gobierno.csv").unlink()
    scan(a)
    c5 = cols(ind)
    check("G6 sin archivo, lo aprobado por Gobierno no se recalcula",
          c5["P_CUENTA"]["estado_gobierno"] == "aprobado" and c5["P_CUENTA"]["policy_tag"] == "PT_SC_ACCOUNT_NUMBERS", c5["P_CUENTA"])

    # ------------------------------------------------------------------ aprendizaje: otro sistema con la misma columna
    sy = T / "out/sy/in"
    sy.mkdir(parents=True)
    tp2 = sy / "sy_tablas.csv"
    with open(tp2, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["tabla_origen", "sistema_origen", "dominio", "subdominio"])
        w.writerow(["SX.stg_sql_tabla1", "SY", "x", "y"])
    a2 = SimpleNamespace(**{**vars(a), "tablas_pos": str(tp2)})
    scan(a2)
    cb = {c["columna"]: c for c in g.read_csv(sy / "sy_columnas.csv")}
    check("P1 sugiere lo que Gobierno aprobó en otro sistema", cb["P_CUENTA"]["tag_sugerido"] == "PT_SC_ACCOUNT_NUMBERS"
          and cb["P_CUENTA"]["estado_gobierno"] == "dev", cb["P_CUENTA"])
    check("P2 lo aprendido no aprueba nada", all(c["estado_gobierno"] != "aprobado" for c in cb.values()))
    check("P3 lo devuelto por Gobierno no se aprende", "Gobierno en" not in cb["P_SALDO"].get("motivo", ""), cb["P_SALDO"])
    learned = g.aprendidas(sy / "sy_columnas.csv")
    check("P4 índice solo con responsable Gobierno y aprobado", set(learned) == {"P_CUENTA", "P_FECHA"}, dict(learned))


# ------------------------------------------------------------------ render: LISTO vs LISTO PRD
spec68 = importlib.util.spec_from_file_location("t68", GEN / "tests/test_v68.py")
t68 = importlib.util.module_from_spec(spec68)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec68.loader.exec_module(t68)      # reutiliza montar/fila de v6.8 (el módulo termina con sys.exit)
    except SystemExit:
        pass
for est, prd in (("aprobado", True), ("dev", False), ("pendiente", False)):
    with tempfile.TemporaryDirectory() as tmp:
        a = t68.montar(tmp)
        t68.g.OUT = Path(tmp) / "out"
        R = t68.g.rutas("zzz")
        R["in"].mkdir(parents=True, exist_ok=True)
        R["out"].mkdir(parents=True, exist_ok=True)
        t68.g.escribir_tablas(R["tablas"], [t68.fila("zzz", "t2", estrategia="snapshot", llave="COL1")])
        t68.g.write_csv(R["columnas"], [{"tabla": "zzz_t2", "orden": "1", "columna": "COL1", "origen": "ddl", "incluir": "sí",
                                         "tipo_std": "STRING", "descripcion": "d", "policy_tag": "PT_IU_OTHERS",
                                         "estado_gobierno": est}], t68.g.COLUMNAS)
        with contextlib.redirect_stdout(io.StringIO()):
            res = t68.g.paso_render(a, "zzz", defaultdict(dict), {})
        r = next(x for x in res if x["tabla"] == "zzz_t2")
        check(f"R-{est}: aval de Gobierno (prd) = {prd}", r["prd"] is prd, r.get("prd"))
        gob_pend = any("pendientes de Gobierno" in x for x in r["pend"])
        check(f"R-{est}: bloquea solo `pendiente`", gob_pend is (est == "pendiente"), r["pend"])
        estado_sin_pend = "BORRADOR" if gob_pend else ("LISTO PRD" if r["prd"] else "LISTO")
        check(f"R-{est}: sin otros pendientes quedaría {estado_sin_pend}",
              estado_sin_pend == {"aprobado": "LISTO PRD", "dev": "LISTO", "pendiente": "BORRADOR"}[est])

# copia a la rama de trabajo y prueba de conexión: LISTO PRD cuenta como lista
spec67 = importlib.util.spec_from_file_location("t67", GEN / "tests/test_v67p.py")
t67 = importlib.util.module_from_spec(spec67)
with contextlib.redirect_stdout(io.StringIO()):
    try:
        spec67.loader.exec_module(t67)
    except SystemExit:
        pass
with tempfile.TemporaryDirectory() as tmp:
    a, art, mod, out_root, info = t67.preparar_copia(tmp, "LISTO PRD")
    sh = (out_root / "copiar_a_repos.sh").read_text(encoding="utf-8")
    check("C1 LISTO PRD entra a copiar_a_repos.sh (tabla y prueba de conexión)",
          "zzz/t1/zzz_t1.yaml" in sh and "all_tables/zzz_all_tables.yaml" in sh and info["en_copia"], sh[-300:])

print(f"\n{sum(RES)} PASS / {len(RES) - sum(RES)} FAIL")
