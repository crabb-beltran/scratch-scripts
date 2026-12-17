"""v6.9: regex de landing cipher dispara solo con _SUCCESS de la carpeta de la tabla (no por avro, no captura sufijos)."""
import re, sys, inspect
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import gen_ingestas as g
ok = fail = 0
def check(n, c):
    global ok, fail
    ok, fail = (ok + 1, fail) if c else (ok, fail + 1)
    if not c: print("FAIL", n)
src = inspect.getsource(g)
check("R0 VERSION 6.12.2", g.VERSION == "6.12.2")
check("R1 plantilla cipher usa _SUCCESS", '/.*_SUCCESS$" if cipher' in src)
check("R2 JDBC sigue en csv (v6.12: anclado a _<tabla>_<fecha>)", 'else f".*_{name}_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\\\\.csv$"' in src)
name = "sy_sttm_customer"
rx = re.compile(f".*_{name}_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/.*_SUCCESS$")
check("R3 dispara con _SUCCESS propio", bool(rx.match("2026-12-03_co_sy_sttm_customer_2026-12-02/sy_SY.STTM_CUSTOMER_2026-12-03_SUCCESS")))
check("R4 no dispara por avro", not rx.match("2026-12-03_co_sy_sttm_customer_2026-12-02/FX.STTM_CUSTOMER_2026_12_03_a.avro"))
check("R5 no captura _c", not rx.match("2026-12-03_co_sy_sttm_customer_c_2026-12-02/_SUCCESS"))
check("R7 patrón SAT real", bool(re.compile(".*_sat_mpdt007_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/.*_SUCCESS$").match("2026-12-03_co_sat_mpdt007_2026-12-02/sat_SAT.MPDT007_2026-12-03_SUCCESS")))
check("R6 no captura _cu", not rx.match("2026-12-03_co_sy_sttm_customer_cu_2026-12-02/_SUCCESS"))
src_rx = [l for l in src.splitlines() if "gcp.gcs.ln.regex" in l and "cipher" in l][0]
check("R8 regex sin llaves de cuantificador (deployer usa str.format)", "]{" not in src_rx)
print(f"\n{ok} PASS / {fail} FAIL")
