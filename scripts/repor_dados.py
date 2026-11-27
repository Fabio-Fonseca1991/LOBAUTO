#!/usr/bin/env python3
"""Repor dados: rebuilds the OPEN pipeline of the Lobauto demo org (closed history is kept).

Steps, in this order: 1 (identity swap), 0 and 0b (cleanup of everything open), 2a..2e (open fleet deals),
3a..3b (open private deals), 4 (leads), 5 (activities), 6 (read-only checks). Full guide: data/demo/LEIA-ME.md.

  python scripts/repor_dados.py                 every step in SIMULAR (nothing is kept); writes the stamp that --real needs
  python scripts/repor_dados.py --real          the real reload (asks for the word REPOR)
  python scripts/repor_dados.py --only 5        one step (1, 0, 0b, 2, 2b, 3, 4, 5, 6); 0 means 0 and 0b
  python scripts/repor_dados.py --check         only compare the data regions, sizes and first lines
  python scripts/repor_dados.py --gerar         rewrite the generated data regions (steps 1 and 5) from the JSON files
  python scripts/repor_dados.py --mostrar       print the commands and the temporary copies without running sf at all

Python 3 standard library only. Exit codes: 0 fine, 1 the checks (step 6) failed, 2 a step stopped, 3 usage, sync, size or not confirmed.
The runner never deploys, never publishes, never calls git, never touches another org.
"""
import argparse
import atexit
import hashlib
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime
try:
    from zoneinfo import ZoneInfo
except ImportError:  # pragma: no cover
    ZoneInfo = None

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEMO = os.path.join(REPO, "data", "demo")
ORG_USERNAME = "fabio@lobauto.com"
ORG_ID = "00DgK00000VcU2DUAV"
REP_USER = "ricardofilipe@lobauto.com"
ADMIN_USER = "fabio@lobauto.com"
LIMITE_CARACTERES = 30000
CARIMBO = os.path.join(tempfile.gettempdir(), "repor_dados_simular_ok.json")
FICHEIROS = {
    "1": "1-empresas.apex", "0": "0-limpar-aberto.apex", "0b": "0b-limpar-leads-atividades.apex",
    "2": "2-pipeline-frota.apex", "3": "3-pipeline-particulares.apex", "4": "4-leads.apex", "5": "5-atividades.apex",
}
DADOS_JSON = ["empresas.json", "nomes.json"]
EXIT_PARAGEM, EXIT_USO = 2, 3


class Uso(Exception):
    """Usage, sync, size or confirmation problem (exit 3)."""


# ---------------------------------------------------------------------------------------------------------------
# Files, regions
# ---------------------------------------------------------------------------------------------------------------
def caminho(nome):
    return os.path.join(DEMO, nome)


def ler(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def escrever(path, texto):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(texto)


def esc(s):
    """Apex string literal escaping, as the generator of the data regions does."""
    return s.replace("\\", "\\\\").replace("'", "\\'")


def unesc(s):
    return re.sub(r"\\(.)", r"\1", s)


def folhas_texto(x):
    """Every leaf of a region is a string (numbers and booleans converted); None stays null."""
    if isinstance(x, dict):
        return {k: folhas_texto(v) for k, v in x.items()}
    if isinstance(x, list):
        return [folhas_texto(v) for v in x]
    if x is None:
        return None
    if isinstance(x, bool):
        return "true" if x else "false"
    return str(x)


def compacto(obj):
    return json.dumps(folhas_texto(obj), ensure_ascii=False, separators=(",", ":"))


def regiao_re(nome):
    return re.compile(
        r"(// <<DADOS " + re.escape(nome) + r">>\n)String DADOS_" + nome.upper() + r" = '(.*)';\n(// <<FIM " + re.escape(nome) + r">>)"
    )


def ler_regiao(texto, nome):
    m = regiao_re(nome).search(texto)
    if not m:
        raise Uso("região %s não encontrada" % nome)
    return json.loads(unesc(m.group(2)))


def pôr_regiao(texto, nome, obj):
    novo = "String DADOS_%s = '%s';" % (nome.upper(), esc(compacto(obj)))
    m = regiao_re(nome).search(texto)
    if not m:
        raise Uso("região %s não encontrada" % nome)
    return texto[: m.start()] + m.group(1) + novo + "\n" + m.group(3) + texto[m.end():]


def esperado_passo1():
    """The two regions of step 1 from empresas.json and nomes.json (same shape the shipped file carries)."""
    empresas = json.loads(ler(caminho("empresas.json")))
    nomes = json.loads(ler(caminho("nomes.json")))
    contas = []
    for e in empresas:
        if e["n"] > 17:
            continue
        contas.append({
            "k": e["k"], "antigo": e["antigo"], "nome": e["nome"], "nif": e["nif"], "rua": e["street"], "cp": e["postal_code"],
            "cidade": e["cidade"], "telefone": e["telefone"], "website": e["website"], "industria": e["industria"], "descricao": e["sector_pt"],
        })
    return {"contas": contas, "nomes": {k: nomes[k] for k in ("negocios", "contactos", "compradores", "textos")}}


def negocios_passo5(frota):
    """The deals the activities attach to: the fleet deals of step 2 (key, new name, account identity, decision-maker, target stage)."""
    return [{"i": r["i"], "n": r["n"], "nif": r["nif"], "ant": r["ant"], "cta": r["cta"], "e": r["e"], "dm": r["dm"]} for r in frota]


def regioes_gerar():
    """Returns {file: {region: object}} that --gerar writes and --check compares."""
    p1 = esperado_passo1()
    frota = ler_regiao(ler(caminho(FICHEIROS["2"])), "frota")
    atividades = ler_regiao(ler(caminho(FICHEIROS["5"])), "atividades")
    atividades["negocios"] = negocios_passo5(frota)
    return {FICHEIROS["1"]: p1, FICHEIROS["5"]: {"atividades": atividades}}


def verificar_ficheiros(real=False):
    """--check: regions in sync, size, first lines. Returns a list of problems."""
    problemas = []
    for nome, regioes in regioes_gerar().items():
        texto = ler(caminho(nome))
        for reg, obj in regioes.items():
            try:
                if compacto(ler_regiao(texto, reg)) != compacto(obj):
                    problemas.append("%s: a região %s não está em sincronia com os JSON (corre --gerar)" % (nome, reg))
            except Uso as e:
                problemas.append("%s: %s" % (nome, e))
    for passo, nome in FICHEIROS.items():
        if not os.path.exists(caminho(nome)):
            if passo == "0b" and not real:
                print("AVISO: %s ainda não existe (o passo 0b só é obrigatório num --real)" % nome)
            else:
                problemas.append("%s: ficheiro em falta" % nome)
            continue
        texto = ler(caminho(nome))
        if len(texto) > LIMITE_CARACTERES:
            problemas.append("%s: %d caracteres (limite %d)" % (nome, len(texto), LIMITE_CARACTERES))
        if texto.count("Boolean SIMULAR = true;") != 1:
            problemas.append("%s: 'Boolean SIMULAR = true;' tem de aparecer exatamente uma vez" % nome)
        if passo in ("2", "3") and texto.count("String FATIA = 'a';") != 1:
            problemas.append("%s: \"String FATIA = 'a';\" tem de aparecer exatamente uma vez" % nome)
    return problemas


def hash_conteudo():
    h = hashlib.sha256()
    for nome in DADOS_JSON + sorted(FICHEIROS.values()) + ["6-verificar.py"]:
        if os.path.exists(caminho(nome)):
            h.update(nome.encode("utf-8"))
            h.update(ler(caminho(nome)).encode("utf-8"))
    # The runner itself too: a change to how it runs the steps needs a new SIMULAR pass.
    h.update(ler(os.path.abspath(__file__)).encode("utf-8"))
    return h.hexdigest()


def fatias():
    frota = ler_regiao(ler(caminho(FICHEIROS["2"])), "frota")
    part = ler_regiao(ler(caminho(FICHEIROS["3"])), "particulares")
    return (sorted({r["f"] for r in frota}), sorted({r["f"] for r in part}), frota, part)


def passos(ordem_fatias):
    """[(name, file key, slice letter)] in run order; 6 is the python checker."""
    fr, pa = ordem_fatias
    lista = [("1", "1", None), ("0", "0", None), ("0b", "0b", None)]
    lista += [("2" + f, "2", f) for f in fr] + [("3" + f, "3", f) for f in pa]
    lista += [("4", "4", None), ("5", "5", None), ("6", None, None)]
    return lista


def escolher(lista, only):
    if not only:
        return lista
    if only == "0":
        alvo = {"0", "0b"}
    else:
        alvo = {only}
    sel = [p for p in lista if p[0] in alvo or (len(only) == 1 and p[0][0] == only and only in "23")]
    if not sel:
        raise Uso("--only %s não existe (passos: %s)" % (only, ", ".join(p[0] for p in lista)))
    return sel


# ---------------------------------------------------------------------------------------------------------------
# sf
# ---------------------------------------------------------------------------------------------------------------
class Sf:
    def __init__(self, org, mostrar):
        self.org = org
        self.mostrar = mostrar

    def correr(self, args):
        linha = subprocess.list2cmdline(["sf"] + args)
        if self.mostrar:
            print("   [mostrar] " + linha)
            return None
        r = subprocess.run(linha, shell=True, capture_output=True, encoding="utf-8", errors="replace")
        texto = r.stdout.strip()
        try:
            return json.loads(texto[texto.index("{"):])
        except (ValueError, json.JSONDecodeError):
            return {"status": 1, "message": (r.stderr or texto)[-500:], "result": {}}

    def consulta(self, soql):
        d = self.correr(["data", "query", "--query", soql, "--target-org", self.org, "--json"])
        if d is None:
            return []
        if d.get("status") != 0:
            raise Uso("consulta falhou: %s | %s" % (soql[:120], d.get("message")))
        return d["result"]["records"]

    def contar(self, soql):
        d = self.correr(["data", "query", "--query", soql, "--target-org", self.org, "--json"])
        if d is None:
            return 0
        if d.get("status") != 0:
            raise Uso("consulta falhou: %s | %s" % (soql[:120], d.get("message")))
        return d["result"]["totalSize"]

    def org_certa(self):
        d = self.correr(["org", "display", "--target-org", self.org, "--json"])
        if d is None:
            return
        r = d.get("result") or {}
        if r.get("username") != ORG_USERNAME or (r.get("id") or "")[:15] != ORG_ID[:15]:
            raise Uso("a org %r não é a org da demo (%s, %s): nada foi feito" % (self.org, ORG_USERNAME, ORG_ID))

    def apex(self, ficheiro):
        return self.correr(["apex", "run", "--file", ficheiro, "--target-org", self.org, "--json"])


RESULT_RE = re.compile(r"\|USER_DEBUG\|\[\d+\]\|ERROR\|RESULT ")
CONTINUACAO_RE = re.compile(r"^\d\d:\d\d:\d\d\.\d+ \(\d+\)\|")


def extrair_resultado(logs):
    """The text of the last 'RESULT ' debug line plus its continuation lines (the log escapes some characters as entities)."""
    linhas = (logs or "").split("\n")
    texto = None
    for i, linha in enumerate(linhas):
        m = RESULT_RE.search(linha)
        if m:
            bloco = [linha[m.end():]]
            for seguinte in linhas[i + 1:]:
                if CONTINUACAO_RE.match(seguinte):
                    break
                bloco.append(seguinte)
            texto = "\n".join(bloco).strip()
    return html.unescape(texto) if texto is not None else None


def classificar(resposta, real):
    """Returns (estado, texto): estado is OK, PARADO, ERRO or SEM_FECHO (no closing line: ask the org)."""
    if resposta is None:
        return "OK", "(modo mostrar: nada foi executado)"
    r = resposta.get("result") or {}
    if r.get("compiled") is False:
        return "ERRO", "ERRO de compilação: %s" % (r.get("compileProblem") or "erro desconhecido")
    if r.get("success") is False or r.get("exceptionMessage"):
        return "ERRO", "ERRO de execução: %s" % (r.get("exceptionMessage") or resposta.get("message") or "erro desconhecido")
    if resposta.get("status") != 0:
        # The call itself failed (network, timeout: "fetch failed"). The Apex may still have run, and in a real run
        # committed, on the server: SEM_FECHO makes the runner ask the org what state the step left.
        return "SEM_FECHO", "LIGAÇÃO: a chamada ao Salesforce falhou (%s)" % (resposta.get("message") or "sem mensagem")
    texto = extrair_resultado(r.get("logs"))
    if texto is None:
        return "SEM_FECHO", "(sem linha RESULT no log)"
    linhas = texto.split("\n")
    if any(l.startswith("PARADO") for l in linhas):
        return "PARADO", texto
    if any(l.startswith("ERRO") for l in linhas):
        return "ERRO", texto
    fecho = "SIMULAR = false: gravado." if real else "SIMULAR = true"
    if not any(l.startswith(fecho) for l in linhas):
        if any(l.startswith("LIMPO") for l in linhas) and any(l.startswith("SIMULAR = ") for l in linhas):
            return "OK", texto
        return "SEM_FECHO", texto
    return "OK", texto


# ---------------------------------------------------------------------------------------------------------------
# Temporary copies
# ---------------------------------------------------------------------------------------------------------------
def copia_temporaria(chave, fatia, real, pasta):
    texto = ler(caminho(FICHEIROS[chave]))
    if real:
        if texto.count("Boolean SIMULAR = true;") != 1:
            raise Uso("%s: não há exatamente um 'Boolean SIMULAR = true;'" % FICHEIROS[chave])
        texto = texto.replace("Boolean SIMULAR = true;", "Boolean SIMULAR = false;")
    if fatia is not None:
        if texto.count("String FATIA = 'a';") != 1:
            raise Uso("%s: não há exatamente um \"String FATIA = 'a';\"" % FICHEIROS[chave])
        texto = texto.replace("String FATIA = 'a';", "String FATIA = '%s';" % fatia)
    if not real and fatia is None:
        return caminho(FICHEIROS[chave])
    destino = os.path.join(pasta, "%s%s-%s" % (chave, fatia or "", "real" if real else "simular") + ".apex")
    escrever(destino, texto)
    return destino


# ---------------------------------------------------------------------------------------------------------------
# Preflight (read-only)
# ---------------------------------------------------------------------------------------------------------------
def aspas(valores):
    return ",".join("'" + str(v).replace("\\", "\\\\").replace("'", "\\'") + "'" for v in valores)


def preflight(sf, frota, part):
    """Read-only checks before step 1. Returns (problems, table lines)."""
    problemas, tabela = [], []
    empresas = json.loads(ler(caminho("empresas.json")))
    nomes = json.loads(ler(caminho("nomes.json")))
    for e in [x for x in empresas if x["n"] <= 17]:
        achadas = sf.consulta(
            "SELECT Id, Name FROM Account WHERE IsPersonAccount = FALSE AND Type != 'Other' AND (NIF__c = '%s' OR Name IN (%s) OR Name = '%s')"
            % (e["nif"], aspas(e["antigo"] or ["-"]), e["nome"].replace("'", "\\'"))
        )
        if len(achadas) != 1:
            problemas.append("empresa %s: %d contas encontradas (esperava 1)" % (e["k"], len(achadas)))
    for c in nomes["compradores"]:
        n = sf.contar("SELECT Id FROM Account WHERE IsPersonAccount = TRUE AND Name = '%s'" % c["nome"].replace("'", "\\'"))
        if n != 1:
            problemas.append("comprador %s: %d contas encontradas (esperava 1)" % (c["nome"], n))
    livros = {"Pricebook B2B Grandes Frotas": {l[0] for r in frota for l in (r["q"] or {}).get("l", [])},
              "Stand Viaturas": {r["m"] for r in part} | {r["pl"] for r in part if r["pl"]}}
    for livro, codigos in livros.items():
        if sf.contar("SELECT Id FROM Pricebook2 WHERE Name = '%s' AND IsActive = TRUE" % livro) != 1:
            problemas.append("livro de preços %s não está ativo" % livro)
            continue
        if codigos:
            ativos = {r["Product2"]["ProductCode"] for r in sf.consulta(
                "SELECT Product2.ProductCode FROM PricebookEntry WHERE Pricebook2.Name = '%s' AND IsActive = TRUE AND Product2.ProductCode IN (%s)"
                % (livro, aspas(sorted(codigos))))}
            em_falta = sorted(codigos - ativos)
            if em_falta:
                problemas.append("%s sem entrada ativa para: %s" % (livro, ", ".join(em_falta)))
    for u in (REP_USER, ADMIN_USER):
        if sf.contar("SELECT Id FROM User WHERE Username = '%s' AND IsActive = TRUE" % u) != 1:
            problemas.append("utilizador %s inativo ou em falta" % u)
    for obj, tipos in (("Opportunity", ["Frota_B2B", "Venda_B2C"]), ("Lead", ["Empresa_B2B", "Particular_B2C"])):
        for t in tipos:
            if sf.contar("SELECT Id FROM RecordType WHERE SobjectType = '%s' AND DeveloperName = '%s' AND IsActive = TRUE" % (obj, t)) != 1:
                problemas.append("tipo de registo %s.%s em falta" % (obj, t))
    # Stock arithmetic: free after step 0 = cars Em Stock + cars Reservado on lines of open deals; needs = accepted fleet lines + private car lines.
    precisa = {}
    for r in frota:
        q = r["q"] or {}
        if q.get("ac") == "true":
            for cod, qtd, _ in q["l"]:
                precisa[cod] = precisa.get(cod, 0) + int(qtd)
    for r in part:
        if r["v"] == "true":
            precisa[r["m"]] = precisa.get(r["m"], 0) + 1
    codigo_de = {r["Id"]: r["ProductCode"] for r in sf.consulta("SELECT Id, ProductCode FROM Product2 WHERE ProductCode != NULL")}
    livres = {}
    for linha in sf.consulta("SELECT Product2Id, COUNT(Id) n FROM Asset WHERE EstadoDeStock__c = 'Em Stock' GROUP BY Product2Id"):
        livres[codigo_de.get(linha["Product2Id"])] = linha["n"]
    for linha in sf.consulta(
        "SELECT Viatura__r.Product2Id FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL AND Viatura__r.EstadoDeStock__c = 'Reservado'"
    ):
        cod = codigo_de.get(linha["Viatura__r"]["Product2Id"])
        livres[cod] = livres.get(cod, 0) + 1
    for cod in sorted(precisa):
        sobra = livres.get(cod, 0) - precisa[cod]
        tabela.append("   stock %-9s livres depois do passo 0: %2d  precisa: %2d  sobra: %2d" % (cod, livres.get(cod, 0), precisa[cod], sobra))
        if sobra < 0:
            problemas.append("stock insuficiente para o modelo %s (faltam %d)" % (cod, -sobra))
    ordens = sf.contar("SELECT Id FROM Order WHERE OpportunityId IN (SELECT Id FROM Opportunity WHERE IsClosed = FALSE)")
    if ordens:
        problemas.append("há %d encomendas de fábrica em negócios abertos (o passo 0 pararia)" % ordens)
    pendentes = sf.contar("SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.Status = 'Pending'")
    tabela.append("   aprovações pendentes agora: %d (o passo 0 recolhe-as)" % pendentes)
    return problemas, tabela


# ---------------------------------------------------------------------------------------------------------------
# State questions after a lost RESULT (read-only)
# ---------------------------------------------------------------------------------------------------------------
def estado_do_passo(sf, passo, fatia, frota, part):
    """Returns 'completo', 'ausente' or 'parcial: ...' by asking the org (used only when a real step lost its closing line)."""
    if passo == "1":
        novos = [c["nome"] for c in json.loads(ler(caminho("empresas.json"))) if c["n"] <= 17]
        n = sf.contar("SELECT Id FROM Account WHERE IsPersonAccount = FALSE AND Name IN (%s)" % aspas(novos))
        return "completo" if n == len(novos) else ("ausente" if n == 0 else "parcial: %d de %d contas com o nome novo" % (n, len(novos)))
    if passo == "0":
        n = sf.contar("SELECT Id FROM Opportunity WHERE IsClosed = FALSE")
        return "completo" if n == 0 else "parcial: restam %d negócios abertos" % n
    if passo == "0b":
        n = sf.contar("SELECT Id FROM Lead WHERE IsConverted = FALSE")
        return "completo" if n == 0 else "parcial: restam %d leads por converter" % n
    if passo in ("2", "3"):
        linhas = [r for r in (frota if passo == "2" else part) if r["f"] == fatia]
        nomes = [r["n"] if passo == "2" else "%s - %%" % r["c"] for r in linhas]
        if passo == "2":
            n = sf.contar("SELECT Id FROM Opportunity WHERE IsClosed = FALSE AND Name IN (%s)" % aspas(nomes))
            return "completo" if n == len(nomes) else ("ausente" if n == 0 else "parcial: %d de %d negócios" % (n, len(nomes)))
        n = sf.contar("SELECT Id FROM Opportunity WHERE IsClosed = FALSE AND RecordType.DeveloperName = 'Venda_B2C' AND Account.Name IN (%s)" % aspas(sorted({r["c"] for r in linhas})))
        return "completo" if n >= len(linhas) else ("ausente" if n == 0 else "parcial: %d negócios de particulares" % n)
    if passo == "4":
        n = sf.contar("SELECT Id FROM Lead WHERE IsConverted = FALSE")
        return "completo" if n == 12 else ("ausente" if n == 0 else "parcial: %d leads abertas" % n)
    if passo == "5":
        n = sf.contar("SELECT Id FROM EmailMessage WHERE MessageIdentifier LIKE '<loba-demo-%@exemplo.invalid>'")
        return "completo" if n == 3 else ("ausente" if n == 0 else "parcial: %d emails" % n)
    return "ausente"


# ---------------------------------------------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------------------------------------------
def linhas_limites(texto):
    return [l for l in (texto or "").split("\n") if l.startswith("LIMITES")]


def correr_passo(sf, nome, chave, fatia, real, pasta, resumo, limites):
    """Runs one step, returns (state, text); the state is OK, PARADO or ERRO."""
    if chave == "0b" and not os.path.exists(caminho(FICHEIROS["0b"])):
        if real and not sf.mostrar:
            raise Uso("falta %s: o passo 0b não pode ser saltado num --real" % FICHEIROS["0b"])
        print("== 0b ==\nAVISO: %s ainda não existe; passo saltado em SIMULAR." % FICHEIROS["0b"])
        resumo.append((nome, "SIMULAR", "SALTADO", 0.0))
        return "OK", ""
    ficheiro = copia_temporaria(chave, fatia, real, pasta)
    if sf.mostrar:
        marcas = [l for l in ler(ficheiro).splitlines() if l.startswith(("Boolean SIMULAR", "String FATIA"))]
        print("   [mostrar] cópia: %s  (%s)" % (ficheiro, " | ".join(marcas)))
    t0 = time.time()
    estado, texto = classificar(sf.apex(ficheiro), real)
    print("== %s ==\n%s" % (nome, texto))
    limites.extend("%s: %s" % (nome, l) for l in linhas_limites(texto))
    resumo.append((nome, "REAL" if real else "SIMULAR", estado, time.time() - t0))
    return estado, texto


def main():
    for fluxo in (sys.stdout, sys.stderr):
        if hasattr(fluxo, "reconfigure"):
            fluxo.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description="Repor dados: rebuilds the open pipeline of the Lobauto demo org.")
    ap.add_argument("--org", default="LobautoOrg")
    ap.add_argument("--only")
    ap.add_argument("--real", action="store_true")
    ap.add_argument("--yes", action="store_true")
    ap.add_argument("--gerar", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--continuar", action="store_true")
    ap.add_argument("--mostrar", action="store_true", help="print the sf commands and temporary copies, run nothing")
    a = ap.parse_args()
    try:
        return executar(a)
    except Uso as e:
        print("USO/SINCRONIA: %s" % e)
        return EXIT_USO


def executar(a):
    if a.gerar:
        for nome, regioes in regioes_gerar().items():
            texto = ler(caminho(nome))
            for reg, obj in regioes.items():
                texto = pôr_regiao(texto, reg, obj)
            escrever(caminho(nome), texto)
            print("regiões reescritas em %s" % nome)
        problemas = verificar_ficheiros()
        for p in problemas:
            print("PROBLEMA: " + p)
        return EXIT_USO if problemas else 0
    problemas = verificar_ficheiros(a.real and not a.mostrar)
    if a.check:
        for p in problemas:
            print("PROBLEMA: " + p)
        print("--check: %s" % ("falhou" if problemas else "tudo em sincronia"))
        return EXIT_USO if problemas else 0
    if problemas:
        raise Uso("; ".join(problemas))
    fr, pa, frota, part = fatias()
    lista = escolher(passos((fr, pa)), a.only)
    sf = Sf(a.org, a.mostrar)
    sf.org_certa()
    pasta = tempfile.mkdtemp(prefix="repor_dados_")
    # The copies with SIMULAR = false must not outlive the run: anyone could run one by hand later and it would commit.
    atexit.register(shutil.rmtree, pasta, True)
    if a.continuar and a.real:
        raise Uso("--continuar não se usa com --real: um passo que falha tem de parar o reload")
    try:
        hoje = datetime.now(ZoneInfo("Europe/Lisbon")).date().isoformat()
    except Exception:  # no tz database (Windows without tzdata): the local date is the same day in Portugal
        hoje = datetime.now().date().isoformat()
    if a.real:
        if not a.mostrar and not (os.path.exists(CARIMBO) and json.loads(ler(CARIMBO)) == {"data": hoje, "org": ORG_ID, "hash": hash_conteudo()}):
            raise Uso("corre primeiro uma passagem SIMULAR completa com a data de hoje (e sem alterar os ficheiros depois)")
    # Preflight: every run, SIMULAR or real. A failure stops before step 1.
    if a.mostrar:
        print("== Preflight == (modo mostrar: não corre consultas)")
    elif not a.only or a.only in ("1", "0", "2", "3"):
        problemas, tabela = preflight(sf, frota, part)
        print("== Preflight (só leitura) ==")
        print("\n".join(tabela) if tabela else "   (sem tabela)")
        if problemas:
            for p in problemas:
                print("PARADO (preflight): " + p)
            return EXIT_PARAGEM
        print("   preflight sem problemas")
    resumo, limites = [], []
    # Only a run that deletes (step 0 and 0b, or step 1's converted leads) shows the plan and asks for the word;
    # a partial re-run of a build step (--only 3b) does not.
    apaga = not a.only or a.only in ("0", "0b", "1")
    if a.real and apaga:
        # (1) the plan of step 0 in SIMULAR, (2) the typed confirmation, (3) every step really.
        print("== Plano do passo 0 (SIMULAR) ==")
        estado_plano, _ = correr_passo(sf, "0 (plano)", "0", None, False, pasta, [], [])
        if estado_plano != "OK" and not a.mostrar:
            # A guard of the cleanup (contracts, delivered cars, orders, trade-ins) would stop step 0 AFTER step 1 renamed
            # everything: stop here, before anything real.
            print("PARADO: o plano do passo 0 não terminou OK (%s): nada foi feito." % estado_plano)
            return EXIT_PARAGEM
        if not a.yes and not a.mostrar:
            if input("Escreve REPOR para apagar o pipeline aberto e reconstruí-lo: ").strip() != "REPOR":
                raise Uso("não confirmado: nada foi feito")
    parou = None
    falhou = False  # any step not OK, also under --continuar: no stamp, exit 2
    for nome, chave, fatia in lista:
        if chave is None:
            continue
        if a.real and nome == "0":
            for volta in range(1, 6):
                estado, texto = correr_passo(sf, "0 (passagem %d)" % volta, "0", None, True, pasta, resumo, limites)
                if estado != "OK" or not re.search(r"\brestam\b", texto):
                    break
            else:
                parou = (nome, "o passo 0 ainda tem negócios depois de 5 passagens")
                break
        else:
            estado, texto = correr_passo(sf, nome, chave, fatia, a.real, pasta, resumo, limites)
        if estado == "SEM_FECHO" and a.real:
            estado_org = estado_do_passo(sf, chave, fatia, frota, part)
            if estado_org == "completo":
                print("AVISO: RESULT perdido, estado confirmado por consulta")
                estado = "OK"
            else:
                print("ERRO: o script não terminou (%s); estado na org: %s" % (nome, estado_org))
                estado = "ERRO"
        elif estado == "SEM_FECHO":
            print("ERRO: o script não terminou")
            estado = "ERRO"
        if estado != "OK":
            falhou = True
        if estado != "OK" and not a.continuar:
            parou = (nome, estado)
            break
    if not falhou and parou is None and not a.real and not a.only and not a.mostrar and all(os.path.exists(caminho(n)) for n in FICHEIROS.values()):
        escrever(CARIMBO, json.dumps({"data": hoje, "org": ORG_ID, "hash": hash_conteudo()}))
        print("SIMULAR completo sem PARADO nem ERRO: carimbo escrito (%s)." % CARIMBO)
    print("\npasso      modo      estado    segundos")
    for nome, modo, estado, seg in resumo:
        print("%-10s %-9s %-9s %6.1f" % (nome, modo, estado, seg))
    for l in limites:
        print("   " + l)
    if parou:
        retomar = parou[0].split(" ")[0]
        print("PAROU em %s (%s)." % parou + (
            " Os passos anteriores ESTÃO gravados; o passo que parou pode ter gravado ou não (cada passo grava tudo ou nada)."
            " Corrige a causa e corre de novo o reload inteiro (--real), ou só este passo: --real --only %s" % retomar
            if a.real else ""))
        return EXIT_PARAGEM
    if falhou:
        print("Houve passos que não terminaram OK (ver a tabela): sem carimbo.")
        return EXIT_PARAGEM
    if any(p[0] == "6" for p in lista):
        if a.real or a.only == "6":
            cmd = [sys.executable, caminho("6-verificar.py"), "--org", a.org]
            print("== 6 ==\n" + subprocess.list2cmdline(cmd))
            if a.mostrar:
                return 0
            return subprocess.run(cmd).returncode
        print("== 6 ==\n6-verificar só depois do --real")
    return 0


if __name__ == "__main__":
    sys.exit(main())
