#!/usr/bin/env python3
"""Valida las variables compartidas después de resolver un conflicto (dbt_project.yml y co/variables.yaml).

Uso (desde cualquier carpeta):
    python verificar_merge_vars.py models   <ruta repo data-models> [--base origin/co-prd]
    python verificar_merge_vars.py artifacts <ruta repo artifacts>  [--base origin/co-prd]
    Opcional: --renombres <mapa.txt> (VIEJA=NUEVA por línea): las borradas que aparecen ahí con la nueva definida cuentan
    como renombre esperado, no como error.

Compara el archivo del árbol de trabajo contra la rama base y reporta, solo con NOMBRES de llaves (nunca valores):
  - llaves duplicadas dentro de un mismo bloque (YAML que GitHub acepta pero que pisa valores en silencio)
  - llaves que estaban en la base y ya no están (pueden romper lo productivo)
  - llaves comunes con valor distinto al de la base
  - variables usadas (var('X') en models/macros o {X} en co/) que no están definidas
  - llaves agregadas que nadie usa (candidatas a no incluir)
  - paridad entre ambientes
Sale con código 1 si hay duplicadas, borradas o usadas sin definir.
"""
import re
import subprocess
import sys
from pathlib import Path

import yaml


class Dup(yaml.SafeLoader):
    dups = []


def _map(loader, node, deep=False):
    vistos = {}
    for k, _ in node.value:
        key = loader.construct_object(k, deep=deep)
        if key in vistos:
            Dup.dups.append((key, vistos[key] + 1, k.start_mark.line + 1))
        vistos[key] = k.start_mark.line
    return yaml.SafeLoader.construct_mapping(loader, node, deep)


Dup.add_constructor(yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, _map)


def cargar(txt):
    Dup.dups = []
    d = yaml.load(txt, Loader=Dup) or {}
    return d, list(Dup.dups)


def git_show(repo, ref, rel):
    r = subprocess.run(["git", "-C", str(repo), "show", f"{ref}:{rel}"], capture_output=True)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""


def bloques_dbt(d):
    """{bloque: {llave: valor}}: 'vars' (nivel superior, sin 'ambientes') y 'ambientes.<env>'."""
    v = dict(d.get("vars") or {})
    amb = v.pop("ambientes", None) or {}
    out = {"vars": {k: x for k, x in v.items() if not isinstance(x, dict)}}
    for e, b in amb.items():
        out[f"ambientes.{e}"] = dict(b or {})
    return out


def bloques_art(d):
    out = {}
    for item in d.get("environments") or []:
        for e, b in (item or {}).items():
            out[e] = dict(b or {})
    return out


def usados(raiz, modo):
    # var('X', <default>) no exige definición: solo cuentan las llamadas sin valor por defecto
    pat = re.compile(r"var\(\s*['\"]([A-Za-z0-9_]+)['\"]\s*\)") if modo == "models" else re.compile(r"\{([A-Z][A-Z0-9_]+)\}")
    dirs = ["models", "macros", "tests", "snapshots", "analyses", "seeds"] if modo == "models" else ["co"]
    u = set()
    for d in dirs:
        for f in Path(raiz).rglob(f"{d}/**/*"):
            if f.is_file() and f.suffix in (".sql", ".yml", ".yaml", ".json") and f.name != "variables.yaml":
                u |= set(pat.findall(f.read_text(encoding="utf-8", errors="replace")))
    return u


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ("models", "artifacts"):
        sys.exit(__doc__)
    modo, repo = sys.argv[1], Path(sys.argv[2])
    base = sys.argv[sys.argv.index("--base") + 1] if "--base" in sys.argv else "origin/co-prd"
    rel = "dbt_project.yml" if modo == "models" else "co/variables.yaml"
    txt = (repo / rel).read_text(encoding="utf-8")
    if re.search(r"^(<<<<<<<|=======|>>>>>>>)", txt, re.M):
        sys.exit(f"ERROR: {rel} todavía tiene marcas de conflicto")
    head, dups = cargar(txt)
    base_d, _ = cargar(git_show(repo, base, rel))
    bl = bloques_dbt if modo == "models" else bloques_art
    H, B = bl(head), bl(base_d)
    ren = {}
    if "--renombres" in sys.argv:
        for l in Path(sys.argv[sys.argv.index("--renombres") + 1]).read_text(encoding="utf-8").splitlines():
            l = l.split("#", 1)[0].strip()
            if "=" in l:
                a, b = (x.strip() for x in l.split("=", 1))
                ren[a] = b
    malo = bool(dups)
    print(f"== {rel} vs {base}")
    print(f"duplicadas: {len(dups)}" + "".join(f"\n  {k} (líneas {a} y {b})" for k, a, b in dups))
    for blk in sorted(set(H) | set(B)):
        h, b = H.get(blk, {}), B.get(blk, {})
        borr = sorted(k for k in set(b) - set(h) if not (k in ren and ren[k] in h))
        renom = sorted(k for k in set(b) - set(h) if k in ren and ren[k] in h)
        dist = sorted(k for k in set(h) & set(b) if str(h[k]) != str(b[k]))
        nuevas = sorted(set(h) - set(b))
        malo |= bool(borr)
        print(f"[{blk}] {len(h)} llaves · nuevas {len(nuevas)} · borradas {len(borr)} · valor distinto {len(dist)}")
        for k in renom:
            print(f"  renombrada: {k} -> {ren[k]}" + ("" if str(b[k]) == str(h[ren[k]]) else " (VALOR DISTINTO)"))
            malo |= str(b[k]) != str(h[ren[k]])
        for t, xs in (("  BORRADA", borr), ("  valor distinto", dist)):
            for k in xs:
                print(f"{t}: {k}")
    definidas = set().union(*H.values()) if H else set()
    u = usados(repo, modo)
    runtime = {"information_date", "extraction_date", "source"}
    falt = sorted(u - definidas - runtime)
    malo |= bool(falt)
    print(f"usadas sin definir: {len(falt)}" + "".join(f"\n  {k}" for k in falt))
    todas_base = set().union(*B.values()) if B else set()
    sin_uso = sorted(k for k in definidas - todas_base if k not in u)
    print(f"agregadas sin uso (candidatas a no incluir): {len(sin_uso)}" + "".join(f"\n  {k}" for k in sin_uso))
    envs = [k for k in H if k != "vars"]
    if len(envs) > 1:
        ref = set(H[envs[0]])
        for e in envs[1:]:
            dif = sorted(ref ^ set(H[e]))
            print(f"paridad {envs[0]} vs {e}: {len(dif)} diferencias" + "".join(f"\n  {k}" for k in dif))
    if modo == "models":
        pt = lambda d: sum(1 for x in d.values() for k in x if k.startswith(("PT_", "POLICY_TAG_")))
        print(f"policy tags: {pt(H)} (base {pt(B)})")
    print("RESULTADO:", "REVISAR" if malo else "OK")
    sys.exit(1 if malo else 0)


if __name__ == "__main__":
    main()
