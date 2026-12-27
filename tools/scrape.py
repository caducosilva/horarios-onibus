#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Atualiza app/assets/schedules.json com os horarios e trajetos das duas cidades:
Mogi das Cruzes (portal da Prefeitura) e Sao Carlos (portal da SOU).

  python tools/scrape.py            as duas cidades
  python tools/scrape.py mogi       so uma (ou: saocarlos)

Cidade que falhar mantem os horarios que ja estavam no arquivo."""
import html as html_lib
import collections
import json, re, sys, time, urllib.request, datetime, os

import sao_carlos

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


def parse_trajetos(html, legenda):
    """Ruas por onde cada trajeto passa: {sentido: {codigo: {"via", "ruas"}}}."""
    trajetos = {}
    codigos = {v.lower(): k for k, v in legenda.items()}
    for art in re.findall(r'<article class="line-itinerary-row">(.*?)</article>', html, re.S):
        nome = clean(re.search(r"<h3>(.*?)</h3>", art, re.S).group(1)).rsplit(" — ", 1)[0].strip()
        sentido = "volta" if "Volta" in re.search(r"Sentido:(.*?)<", art, re.S).group(1) else "ida"
        regular = nome.lower() == "regular"
        codigo = codigos.get(nome.lower(), "" if regular else None)
        ruas = list(dict.fromkeys(clean(x) for x in re.findall(r'<span class="k-tag">(.*?)</span>', art, re.S)))
        if codigo is None or not ruas:
            continue
        trajetos.setdefault(sentido, {})[codigo] = {"via": "" if regular else nome, "ruas": ruas}
    return trajetos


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


def coletar_mogi():
    linhas = listar_linhas()
    print(f"{len(linhas)} linhas encontradas", file=sys.stderr)
    result = []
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
                "trajetos": parse_trajetos(html, legenda),
            })
            print(f"[{i}/{len(linhas)}] {code} OK "
                  f"({sum(len(v) for d in horarios.values() for v in d.values())} horarios)",
                  file=sys.stderr)
        except Exception as e:
            print(f"[{i}/{len(linhas)}] {code} FALHA: {e}", file=sys.stderr)
        time.sleep(0.3)
    # nunca trocar a base boa por uma coleta incompleta (site fora do ar ou layout novo)
    if len(result) < 0.9 * len(linhas) or len(linhas) < 50:
        raise ValueError(f"coleta incompleta: {len(result)} de {len(linhas)} linhas")
    return result


CIDADES = {
    "mogi": ("Mogi das Cruzes", BASE + "/site/transportes", coletar_mogi),
    "saocarlos": ("São Carlos", "https://soutransportes.com.br/sao-carlos/linhas-e-horarios/",
                  lambda: sao_carlos.coletar(ordenar)),
}


def main():
    pedidas = sys.argv[1:] or list(CIDADES)
    with open(OUT, encoding="utf-8") as f:
        atual = json.load(f)
    linhas = collections.defaultdict(list)
    for l in atual["linhas"]:
        linhas[l["cidade"]].append(l)
    datas = atual.get("atualizado", {"Mogi das Cruzes": atual["data_versao"]})
    hoje = datetime.date.today().isoformat()
    falhas = []
    for chave in pedidas:
        cidade, _, coletar = CIDADES[chave]
        try:
            novas = coletar()
            if len(novas) < 0.8 * len(linhas[cidade]):
                raise ValueError(f"vieram {len(novas)} linhas e havia {len(linhas[cidade])}")
            linhas[cidade], datas[cidade] = novas, hoje
        except Exception as e:
            falhas.append(cidade)
            print(f"{cidade}: {e}. Os horarios anteriores foram mantidos.", file=sys.stderr)
    if len(falhas) == len(pedidas):
        sys.exit("Nada foi gravado.")

    todas = [l for cidade, _, _ in CIDADES.values() for l in linhas[cidade]]
    payload = {
        "data_versao": max(datas.values()),
        "gerado_em": datetime.datetime.now().isoformat(timespec="seconds"),
        "fonte": BASE + "/site/transportes",
        "fontes": {c: url for c, url, _ in CIDADES.values()},
        "atualizado": datas,
        "total_linhas": len(todas),
        "cidades": [c for c, _, _ in CIDADES.values() if linhas[c]],
        "linhas": todas,
    }
    with open(OUT + ".novo", "w", encoding="utf-8", newline="\n") as f:
        json.dump(payload, f, ensure_ascii=False, separators=(",", ":"))
    os.replace(OUT + ".novo", OUT)
    print(f"OK -> {OUT}: " + ", ".join(f"{c} {len(linhas[c])} linhas" for c in payload["cidades"]), file=sys.stderr)
    if falhas:
        sys.exit(2)


if __name__ == "__main__":
    main()
