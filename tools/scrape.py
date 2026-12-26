#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Raspa todos os horarios de onibus do site da Prefeitura de Mogi das Cruzes.
Gera schedules.json com a versao (data de geracao) e os horarios de cada linha,
EXCLUINDO os itinerarios (logradouros)."""
import html as html_lib
import json, re, sys, time, urllib.request, datetime, os

BASE = "https://mobilidadeservicos.mogidascruzes.sp.gov.br"
UA = {"User-Agent": "Mozilla/5.0 (mogi-onibus scraper)"}
OUT = os.path.join(os.path.dirname(__file__), "..", "app", "assets", "schedules.json")


def get(url, tries=3):
    last = None
    for _ in range(tries):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.read()
        except Exception as e:
            last = e
            time.sleep(2)
    raise last


def listar_linhas():
    data = json.loads(get(BASE + "/buscar-linha?query=").decode("utf-8"))
    out = []
    for x in data.get("linhas", []):
        out.append({"linha": x["linha"], "nome": x.get("nome", "").strip()})
    # dedup preservando ordem
    seen, uniq = set(), []
    for x in out:
        if x["linha"] not in seen:
            seen.add(x["linha"]); uniq.append(x)
    return uniq


def clean(s):
    s = html_lib.unescape(re.sub(r"<[^>]+>", "", s))
    return re.sub(r"\s+", " ", s).strip()


DIAS = [("util", "til"), ("sabado", "bado"), ("domingo", "omingo")]


def parse_pagina(html):
    """Extrai dados gerais e horarios da pagina de uma linha (layout de 2026)."""
    html = re.sub(r"<(script|style)\b.*?</\1>", "", html, flags=re.S)
    info = {}
    m = re.search(r'<h1 class="page-title">(.*?)</h1>', html, re.S)
    info["titulo"] = clean(m.group(1)) if m else ""
    for label, key in (("Ponto A", "ponto_a"), ("Ponto B", "ponto_b")):
        m = re.search(label + r":\s*<b>(.*?)</b>", html, re.S)
        info[key] = clean(m.group(1)) if m else ""
    m = re.search(r'<div class="chip-row"[^>]*>(.*?)</div>', html, re.S)
    chips = [clean(x) for x in re.findall(r"<span[^>]*>(.*?)</span>", m.group(1), re.S)] if m else []
    for key, valor in zip(("sentido", "dias", "empresa"), chips):
        info[key] = valor
    m = re.search(r"Obs(?:erva[^<:]*)?:\s*(?:</[^>]+>)?\s*(.*?)</(?:p|div)>", html, re.S)
    info["obs"] = clean(m.group(1)) if m else ""

    horarios, variantes, legenda = {}, {}, {}
    for bloco in re.findall(r'<details class="k-accordion"[^>]*>(.*?)</details>', html, re.S):
        titulo = clean(re.search(r"<summary>.*?<span>(.*?)</span>", bloco, re.S).group(1))
        dia = next((k for k, trecho in DIAS if trecho in titulo), None)
        if not dia or 'class="k-time"' not in bloco:
            continue
        for parte in re.split(r'<div class="k-block">', bloco)[1:]:
            sentido = "volta" if "Ponto B" in parte.split("</span>")[0] else "ida"
            for hora, resto in re.findall(r'<span class="k-time">\s*(\d{2}:\d{2})(.*?)</span>', parte, re.S):
                horarios.setdefault(dia, {}).setdefault(sentido, []).append(hora)
                v = re.search(r'<small title="([^"]*)">\s*(\w+)', resto)
                variantes.setdefault(dia, {}).setdefault(sentido, []).append(v.group(2) if v else "")
                if v:
                    legenda[v.group(2)] = clean(v.group(1))
    return info, horarios, variantes, legenda


def minutos(hora):
    """Minutos do dia de operacao: ate as 2h59 ainda conta como o dia anterior."""
    h, m = map(int, hora.split(":"))
    return (h + 24 if h < 3 else h) * 60 + m


def ordenar(horarios, variantes):
    """O site publica alguns horarios fora de ordem ou repetidos."""
    for dia, sentidos in horarios.items():
        for sentido, horas in sentidos.items():
            pares = dict.fromkeys(zip(horas, variantes[dia][sentido]))
            pares = sorted(pares, key=lambda p: minutos(p[0]))
            sentidos[sentido] = [h for h, _ in pares]
            variantes[dia][sentido] = [v for _, v in pares]


def main():
    linhas = listar_linhas()
    print(f"{len(linhas)} linhas encontradas", file=sys.stderr)
    result, falhas = [], []
    for i, ln in enumerate(linhas, 1):
        code = ln["linha"]
        try:
            html = get(f"{BASE}/site/transportes/linha/{code}").decode("utf-8")
            info, horarios, variantes, legenda = parse_pagina(html)
            if not any(v for d in horarios.values() for v in d.values()):
                raise ValueError("pagina sem horarios")
            ordenar(horarios, variantes)
            result.append({
                "cidade": "Mogi das Cruzes",
                "estado": "SP",
                "linha": code,
                "nome": ln["nome"] or info.get("titulo", ""),
                "titulo": info.get("titulo", ""),
                "ponto_a": info.get("ponto_a", ""),
                "ponto_b": info.get("ponto_b", ""),
                "sentido": info.get("sentido", ""),
                "dias": info.get("dias", ""),
                "empresa": info.get("empresa", ""),
                "obs": info.get("obs", ""),
                "horarios": horarios,
                "variantes": variantes,
                "legenda": legenda,
            })
            print(f"[{i}/{len(linhas)}] {code} OK "
                  f"({sum(len(v) for d in horarios.values() for v in d.values())} horarios)",
                  file=sys.stderr)
        except Exception as e:
            falhas.append(code)
            print(f"[{i}/{len(linhas)}] {code} FALHA: {e}", file=sys.stderr)
        time.sleep(0.3)

    # nunca trocar a base boa por uma coleta incompleta (site fora do ar ou layout novo)
    if len(result) < 0.9 * len(linhas) or len(linhas) < 50:
        sys.exit(f"Coleta incompleta: {len(result)} de {len(linhas)} linhas. Nada foi gravado.")

    today = datetime.date.today().isoformat()
    payload = {
        "data_versao": today,
        "gerado_em": datetime.datetime.now().isoformat(timespec="seconds"),
        "fonte": BASE + "/site/transportes",
        "total_linhas": len(result),
        "cidades": ["Mogi das Cruzes"],
        "linhas": result,
    }
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False, indent=1)
    print(f"OK -> {OUT} ({len(result)} linhas)", file=sys.stderr)


if __name__ == "__main__":
    main()
