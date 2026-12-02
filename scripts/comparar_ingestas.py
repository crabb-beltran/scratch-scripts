#!/usr/bin/env python3
"""Compara la ESTRUCTURA de dos YAML de ingesta (uno que funciona vs uno generado) sin mostrar valores sensibles.

Uso (desde el repo de artifacts):
  python comparar_ingestas.py <ref_ok>:<ruta_ok> <ref_gen>:<ruta_gen>
  ej: python comparar_ingestas.py origin/co-dev:co/data_source/sistema_a/x/sistema_a_x.yaml origin/co-dev:co/data_source/sistema_b/y/sistema_b_y.yaml
  <ref> puede ser una rama/commit o 'WT' (archivo de trabajo).

Muestra: rutas que solo están en uno, valores distintos (solo de campos de formato/configuración o referencias {LLAVE};
los literales se reportan como <literal N car.>), y estilo de texto (indentación de listas, comillas, fin de línea).
"""
import re, subprocess, sys
import yaml

SEGUROS = {"update_type", "quote_mode", "escapechar", "separator", "quotechar", "encoding", "type", "regex", "batch_size",
           "process_file", "raw_skip_lines", "oracle_connection_type", "scheduling", "timeout", "cpu", "memory", "retention",
           "periodicity", "update_frequency", "available_schedule", "raw_table", "raw_schema", "dbt_model", "version",
           "file.type", "csv.encoding", "source.batch_size", "dag_version", "load_type", "write_disposition", "format",
           "source_format", "field_delimiter", "skip_leading_rows", "allow_quoted_newlines", "null_marker", "compression"}
MARK = re.compile(r"^\{[A-Z][A-Z0-9_\-]*\}$|^<[A-Z][A-Z0-9_]*>$")

def leer(spec):
    ref, _, ruta = spec.partition(":")
    if ref == "WT":
        return open(ruta, "rb").read()
    r = subprocess.run(["git", "show", f"{ref}:{ruta}"], capture_output=True)
    if r.returncode:
        sys.exit(f"no se pudo leer {spec}: {r.stderr.decode(errors='replace').strip()}")
    return r.stdout

def cargar(txt):
    safe = re.sub(r"(?<![{$])\{([A-Z][A-Z0-9_\-]*)\}(?!\})", r"__K_\1__", txt)
    d = yaml.safe_load(safe) or {}
    def back(x):
        if isinstance(x, dict): return {k: back(v) for k, v in x.items()}
        if isinstance(x, list): return [back(v) for v in x]
        return re.sub(r"__K_([A-Z0-9_\-]+)__", r"{\1}", x) if isinstance(x, str) else x
    return back(d)

def plano(d, pre=""):
    out = {}
    if isinstance(d, dict):
        for k, v in d.items():
            out.update(plano(v, f"{pre}.{k}" if pre else str(k)))
    elif isinstance(d, list):
        if all(isinstance(i, dict) and "key" in i and "value" in i for i in d) and d:
            for i in d:
                out.update(plano(i["value"], f"{pre}#{i['key']}"))
        else:
            for n, i in enumerate(d):
                out.update(plano(i, f"{pre}[{n}]"))
    else:
        out[pre] = d
    return out

def mostrar(ruta, v):
    hoja = re.split(r"[.#]", ruta)[-1]
    s = "" if v is None else str(v)
    if isinstance(v, (bool, int, float)) or MARK.match(s) or hoja in SEGUROS or ruta.split("#")[-1] in SEGUROS:
        return repr(v) if len(s) <= 60 else f"<{len(s)} car.>"
    if "\n" in s:
        return f"<bloque {s.count(chr(10)) + 1} líneas>"
    return f"<literal {len(s)} car.>"

def estilo(raw):
    t = raw.decode("utf-8", "replace")
    ls = t.replace("\r\n", "\n").split("\n")
    listas_al_nivel = sum(1 for i, l in enumerate(ls[1:], 1) if l.lstrip().startswith("- ")
                          and ls[i - 1].rstrip().endswith(":") and len(l) - len(l.lstrip()) == len(ls[i - 1]) - len(ls[i - 1].lstrip()))
    return {"fin_de_linea": "CRLF" if b"\r\n" in raw else "LF", "tabs": t.count("\t"),
            "listas_sin_indentar": listas_al_nivel, "comillas_simples": t.count("'"), "comillas_dobles": t.count('"'),
            "bloques_literal_|": len(re.findall(r":\s*\|[-+]?\s*$", t, re.M)), "lineas": len(ls)}

a_raw, b_raw = leer(sys.argv[1]), leer(sys.argv[2])
A, B = plano(cargar(a_raw.decode("utf-8", "replace"))), plano(cargar(b_raw.decode("utf-8", "replace")))
print(f"OK  = {sys.argv[1]}\nGEN = {sys.argv[2]}\n")
print("== Solo en OK (el generado no lo tiene):")
for k in sorted(set(A) - set(B)): print(f"  - {k} = {mostrar(k, A[k])}")
print("== Solo en GEN (el que funciona no lo tiene):")
for k in sorted(set(B) - set(A)): print(f"  + {k} = {mostrar(k, B[k])}")
print("== Valor distinto:")
for k in sorted(set(A) & set(B)):
    if A[k] != B[k]:
        print(f"  ~ {k}: OK {mostrar(k, A[k])} | GEN {mostrar(k, B[k])}" + ("  (tipo distinto)" if type(A[k]) != type(B[k]) else ""))
print("== Estilo de texto:")
ea, eb = estilo(a_raw), estilo(b_raw)
for k in ea: print(f"  {k:22} OK {ea[k]!s:6} GEN {eb[k]}")
