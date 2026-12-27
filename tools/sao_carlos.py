#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""Horarios e trajetos de Sao Carlos, do portal oficial da concessionaria SOU.

O site da SOU (soutransportes.com.br/sao-carlos/linhas-e-horarios) abre o portal
publico bus2.info/2you, que le os dados desta API aberta. Uma consulta por linha
e uma por trajeto, com pausa e identificacao do projeto."""
import collections, json, math, os, re, sys, time, unicodedata, urllib.parse, urllib.request

API = "https://cdn.bus2.studio/api/"
PROJETO = 317
UA = {"User-Agent": "horarios-onibus/2.1 (+https://github.com/caducosilva/horarios-onibus)"}
AQUI = os.path.dirname(os.path.abspath(__file__))
PONTOS = os.path.join(AQUI, "sao_carlos_pontos.json")    # nome dos pontos finais
BAIRROS = os.path.join(AQUI, "sao_carlos_bairros.json")  # bairro de cada rua (ViaCEP)


def baixar(url, tries=3):
    for k in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30) as r:
                return json.loads(r.read().decode("utf-8"))
        except Exception:
            if k == tries - 1:
                raise
            time.sleep(3)


def api(caminho):
    time.sleep(0.3)
    return baixar(API + caminho)


def simples(s):
    s = unicodedata.normalize("NFD", s.lower())
    return "".join(c for c in s if unicodedata.category(c) != "Mn")


def metros(a, b):
    return math.hypot((a[0] - b[0]) * 111000, (a[1] - b[1]) * 103000)


# ---------- nomes ----------
TIPOS = {"R.": "Rua", "Av.": "Avenida", "Estr.": "Estrada", "Rod.": "Rodovia", "Trav.": "Travessa"}


def rua_e_bairro(nome):
    """'R. Bento Carlos 467 - Centreville Sao Carlos - SP ...' -> rua, bairro."""
    m = re.match(r"(.*?)\s*S[aã]o Carlos - (?:SP|S[aã]o Paulo)\b", nome.rstrip())
    # a rua pode se chamar "Avenida Sao Carlos": vale a ultima ocorrencia
    g = re.match(r"(.*)\s+S[aã]o Carlos - (?:SP|S[aã]o Paulo)\b", nome.rstrip())
    base = (g or m).group(1).strip() if (g or m) else nome
    base = re.sub(r"\s*S[aã]o Carlos - (?:SP|S[aã]o Paulo)?$", "", base) if base.count(" - ") > 1 else base
    rua, _, bairro = base.partition(" - ")
    h = re.search(r"\s*(?:\d+\s+)?(Conjunto Hab\. .*|Cidade Aracy)$", rua)
    if h and not bairro:
        bairro, rua = h.group(1), rua[:h.start()]
    rua = re.split(r"\s+\d", rua)[0].strip()
    if rua.startswith("Unnamed"):
        rua = ""
    p = rua.split(" ")
    p[0] = TIPOS.get(p[0], p[0])
    rua = " ".join(x.lower() if i and x in ("De", "Da", "Do", "Das", "Dos", "E") else x
                   for i, x in enumerate(p))
    return rua, nome_bairro(bairro)


TROCAS = [(r"^Conjunto Hab(\.|itacional) ", ""), (r"^(Habitacional|Municipal) (?=São Carlos)", ""),
          (r"^Azulville I$", "Azulville"), (r"^Jardim Jockey Clube$", "Jockey Club"),
          (r"^Residencial (Deputado José |Eduardo |Monsenhor )?(?=Zavaglia|Abdelnur|Romeu|Samambaia|Arcoville)", ""),
          (r"^Parque Residencial (?=Maria)", ""), (r" Residencial$", ""), (r" Schimidt$", " Schmidt"),
          (r"^Residencial Itamarati$", "Itamaraty"), (r"^Residencial Parque ", "Parque "), (r"^Lot\. Hab\. ", ""), (r"^Loteamento (Social |de Interesse Social )?", ""),
          (r"^Jardim Social ", ""), (r" \(Gleba.*", ""), (r" Gleba .*", ""), (r"^Parque Santa Fel[ií]cia Jardim$", "Santa Felícia"),
          (r"^Jardim Jockei Club A$", "Jockey Club"), (r"^Jardim J[oó]ckei Clube?.*", "Jockey Club"),
          (r"Nossa Sra\.", "Nossa Senhora"), (r"Santa Me\. ", "Santa Madre "), (r"Hikare", "Hikari"),
          (r"^Parque Res\. Maria Stell$", "Maria Stella Fagá"), (r"^Maria Stella Faga$", "Maria Stella Fagá")]
ACENTOS = {"Sao": "São", "Joao": "João", "Jose": "José", "Antonio": "Antônio", "Sabara": "Sabará",
           "Paraiso": "Paraíso", "Tangara": "Tangará", "Centenario": "Centenário", "Conceicao": "Conceição",
           "Brasilia": "Brasília", "Chacara": "Chácara", "Fatima": "Fátima", "Monica": "Mônica", "Sonia": "Sônia"}


def nome_bairro(b):
    b = b.strip()
    for de, para in TROCAS:
        b = re.sub(de, para, b)
    return " ".join(ACENTOS.get(x, x) for x in b.split())


# ---------- bairros ----------
def bairros_das_ruas(ruas):
    """Bairro oficial de cada rua. So consulta o ViaCEP para rua ainda desconhecida."""
    cache = json.load(open(BAIRROS, encoding="utf-8")) if os.path.exists(BAIRROS) else {}
    novas = sorted(r for r in ruas if r and r not in cache)
    for n, rua in enumerate(novas, 1):
        termo = re.sub(r"\S*[.|]\S*", " ", rua.split(" ", 1)[-1])  # sem abreviacao
        termo = re.sub(r"\s+", " ", termo).strip()
        if len(termo) < 3:
            cache[rua] = ""
            continue
        try:
            q = urllib.parse.quote(termo)
            dados = baixar(f"https://viacep.com.br/ws/SP/S%C3%A3o%20Carlos/{q}/json/", 2)
        except Exception as e:
            print(f"bairro de {rua}: {e}", file=sys.stderr)
            continue
        iguais = [x for x in dados if simples(x["logradouro"]).endswith(simples(termo))]
        nomes = {nome_bairro(x["bairro"]) for x in iguais if x["bairro"]}
        cache[rua] = nomes.pop() if len(nomes) == 1 else ""  # rua de varios bairros: decide pela distancia
        time.sleep(0.4)
        if n % 50 == 0:
            print(f"bairros: {n}/{len(novas)}", file=sys.stderr)
    with open(BAIRROS, "w", encoding="utf-8", newline="\n") as f:
        json.dump(dict(sorted(cache.items())), f, ensure_ascii=False, indent=1)
    return cache


def localizar(viagens):
    """rua e bairro de cada parada: o da fonte, o da rua ou o da parada mais perto (400 m)."""
    paradas = {s["stopId"]: s for t in viagens.values() for s in t["stops"]}
    lido = {i: rua_e_bairro(s["name"]) for i, s in paradas.items()}
    por_rua = bairros_das_ruas({r for r, b in lido.values() if not b})
    certo = {i: b or nome_bairro(por_rua.get(r, "")) for i, (r, b) in lido.items()}
    pos = {i: (s["lat"], s["lng"]) for i, s in paradas.items()}
    com = [(pos[i], b) for i, b in certo.items() if b]
    saida = {}
    for i, (rua, _) in lido.items():
        b = certo[i]
        if not b:
            d, perto = min((metros(pos[i], p), n) for p, n in com)
            b = perto if d <= 400 else ""
        saida[i] = (rua, b, pos[i])
    return saida


# ---------- trajetos ----------
ABREV = [(r"\bE\. Fepasa", "Estação Fepasa"), (r"\bPq\.", "Parque"), (r"\bJd\.", "Jardim"), (r"\bSta\b", "Santa"),
         (r"\bSto\b", "Santo"), (r"\bH\.U\.", "Hospital Universitário"), (r"\bAssent\.", "Assentamento"),
         (r"\bvia via\b", "via"), (r"\bItaipu\b", "Itaipú"), (r"\bFund\. Casa", "Fundação Casa"), (r"\bEletrolux\b", "Electrolux"),
         (r"\bH\. Universitário", "Hospital Universitário"), (r"\bMajor J\.", "Major José"), (r"\bPICCIN\b", "Piccin"),
         (r"\bAv\.", "Avenida"), (r"\bSanta Felicia\b", "Santa Felícia"), (r"\bArnon de Melo\b", "Arnon de Mello"),
         (r"\bAstolpho L\. Prado", "Astolpho Luiz do Prado"), (r"\s*/\s*", ", ")]


def por_extenso(nome):
    for de, para in ABREV:
        nome = re.sub(de, para, nome)
    return nome


def via(nome):
    nome = por_extenso(nome)
    m = re.search(r"\bvia (.*)", nome)
    return re.sub(r"\s*\(.*", "", m.group(1)).strip(" ,") if m else ""


def nome_ponto(parada, onde, pontos):
    p = onde[parada["stopId"]]
    d, nome = min((metros(p[2], (x["lat"], x["lng"])), x["nome"]) for x in pontos)
    if d <= 260:
        return nome
    print(f"ponto final sem nome em {os.path.basename(PONTOS)}: {p}", file=sys.stderr)
    return p[1] or p[0]


def unicos(itens):
    """Na ordem, sem repetir nem por acento ou abreviacao ("Dr. Padua" e "Doutor Pádua")."""
    vistos = {}
    for x in itens:
        for de, para in ((r"\bDr\.", "Doutor"), (r"\bProf\.", "Professor"), (r"\bEng\.", "Engenheiro"),
                         (r"\bMun\.", "Municipal"), (r"\bMaj\.", "Major"), (r"\bMal\.", "Marechal"),
                         (r"\bCap\.", "Capitão"), (r"\bTrab\.", "Trabalhador"), (r"\bCel\.", "Coronel")):
            x = re.sub(de, para, x)
        if x and simples(x) not in vistos or sum(map(ord, x)) > sum(map(ord, vistos.get(simples(x), x))):
            vistos[simples(x)] = x  # fica a grafia com acento
    return list(vistos.values())


def montar_linha(rota, tabela, viagens, onde, pontos):
    # calendario: dia comum de cada servico; servico so de datas avulsas e o de feriado
    datas = collections.defaultdict(set)
    for e in tabela.get("exceptions", []):
        if e["type"] == 1:
            datas[e["serviceId"]].add(e["date"])
    cru = collections.defaultdict(lambda: collections.defaultdict(list))
    especiais = set()
    for d in tabela["directions"]:
        sentido = "volta" if d["directionId"] == 1 else "ida"
        for s in d["services"]:
            dias = s["days"]  # domingo..sabado
            if s["desc"] == "calendar-dates":
                tipos = ["feriado"]
                especiais |= {s["start"], s["end"]} | datas[s["serviceId"]]
            else:
                if any(dias[1:6]) and not all(dias[1:6]):
                    raise ValueError(f"linha {rota['shortName']}: servico so em parte da semana {dias}")
                tipos = [t for t, tem in (("util", dias[1]), ("sabado", dias[6]), ("domingo", dias[0])) if tem]
            for p in s["departures"]:
                for t in tipos:
                    cru[t][sentido].append((p["dep"][:5], p["seq"]))

    trip = {("volta" if t["directionId"] == 1 else "ida", t["seq"]): t for t in tabela["trips"]}
    trajetos, codigo = {}, {}
    for sentido in ("ida", "volta"):
        uso = collections.Counter(q for t in cru if t != "feriado" for _, q in cru[t][sentido])
        for t in cru:
            for _, q in cru[t][sentido]:
                uso.setdefault(q, 0)
        feitos = []
        nomes = {q: [nome_ponto(p, onde, pontos) for p in (ps[0], ps[-1])]
                 for q in uso for ps in [viagens[str(trip[(sentido, q)]["tripId"])]["stops"]]}
        # o mais comum primeiro; no empate, o que combina com o nome da linha
        titulo = por_extenso(rota["longName"])
        ordem = lambda q: (-uso[q], -sum(n in titulo for n in nomes[q]), q)
        for q in sorted(uso, key=ordem):
            t = trip[(sentido, q)]
            ps = viagens[str(t["tripId"])]["stops"]
            sai, vai = nomes[q]
            novo = {"sai": sai, "vai": vai,
                    "via": ", ".join(v for v in via(t["tripDesc"]).split(", ") if v not in (sai, vai)),
                    "bairros": unicos(onde[p["stopId"]][1] for p in ps),
                    "ruas": unicos(onde[p["stopId"]][0] for p in ps)}
            # mesmo caminho para quem viaja: mesmos pontos, mesmo "via" e nenhum bairro ou rua a mais
            rot = lambda x: (x["sai"], x["vai"], x["via"])
            igual = next((c for c, x in feitos if rot(x) == rot(novo) and set(novo["bairros"]) <= set(x["bairros"])
                          and set(novo["ruas"]) <= set(x["ruas"])), None)
            if igual is None:
                igual = chr(64 + len(feitos)) if feitos else ""  # o mais comum fica sem letra
                feitos.append((igual, novo))
            codigo[(sentido, q)] = igual
        # duas legendas iguais: acrescenta o que so aquele trajeto tem
        for c, x in feitos:
            iguais = [y for k, y in feitos if k != c and rot(y) == rot(x)]
            if iguais and c:
                outros = {b for y in iguais for b in y["bairros"]}
                ruas = {r for y in iguais for r in y["ruas"]}
                dif = [b for b in x["bairros"] if b not in outros] or [r for r in x["ruas"] if r not in ruas]
                x["passa"] = ", ".join(dif[:3])
        if feitos:
            trajetos[sentido] = dict(feitos)

    horarios, variantes = {}, {}
    for t in ("util", "sabado", "domingo", "feriado"):
        for sentido in ("ida", "volta"):
            pares = [(h, codigo[(sentido, q)]) for h, q in cru.get(t, {}).get(sentido, [])]
            if pares:
                horarios.setdefault(t, {})[sentido] = [h for h, _ in pares]
                variantes.setdefault(t, {})[sentido] = [c for _, c in pares]
    # feriado igual ao domingo nao precisa de tabela propria
    if horarios.get("feriado") == horarios.get("domingo") and variantes.get("feriado") == variantes.get("domingo"):
        horarios.pop("feriado", None); variantes.pop("feriado", None)

    a = trajetos.get("ida", trajetos.get("volta"))[""]
    b = trajetos["volta"][""] if "ida" in trajetos and "volta" in trajetos else None
    circular = b is None and a["sai"] == a["vai"]
    nome = re.sub(r"\s+[xX]\s+", " x ", por_extenso(rota["longName"])).strip(" .")
    linha = {
        "cidade": "São Carlos", "estado": "SP", "linha": rota["shortName"], "nome": nome, "titulo": nome,
        "ponto_a": a["sai"], "ponto_b": b["sai"] if b else ("Circular" if circular else a["vai"]),
        "sentido": "Circular" if circular else "Ida e volta", "dias": "", "empresa": "SOU Transportes", "obs": "",
        "horarios": horarios, "variantes": variantes, "legenda": {}, "trajetos": trajetos,
    }
    if "feriado" in horarios:
        linha["datas_feriado"] = sorted(especiais)
    return linha


def baixar_tudo():
    rotas = api(f"routes?origin=web&project_id={PROJETO}")
    tabelas, viagens = {}, {}
    for i, r in enumerate(rotas, 1):
        d = api(f"timetable?origin=web&v=2&project_id={PROJETO}&route_id={r['routeId']}")
        tabelas[str(r["routeId"])] = d
        for t in d["timetable"]["trips"]:
            viagens[str(t["tripId"])] = api(f"trip-details?origin=web&v=2&trip_id={t['tripId']}")
        print(f"[{i}/{len(rotas)}] {r['shortName']} OK ({len(d['timetable']['trips'])} trajetos)", file=sys.stderr)
    return tabelas, viagens


def coletar(ordenar, bruto=None):
    tabelas, viagens = bruto or baixar_tudo()
    if len(tabelas) < 30:
        raise ValueError(f"so {len(tabelas)} linhas em Sao Carlos")
    onde = localizar(viagens)
    pontos = json.load(open(PONTOS, encoding="utf-8"))
    linhas = []
    for d in tabelas.values():
        l = montar_linha(d, d["timetable"], viagens, onde, pontos)
        ordenar(l["horarios"], l["variantes"])
        linhas.append(l)
    return sorted(linhas, key=lambda l: (not l["linha"].isdigit(), l["linha"].zfill(6)))
