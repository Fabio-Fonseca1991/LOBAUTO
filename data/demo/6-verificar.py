#!/usr/bin/env python3
"""6-verificar: read-only checks of the Lobauto demo org after the reload ("Repor dados").

  python data/demo/6-verificar.py [--org LobautoOrg]

One line per check: PASS Vnn / FAIL Vnn / WARN V19, then up to 20 offending rows. Ends with
TOTAL pass=x fail=y warn=w excecoes=e. Exit code 1 on any FAIL, else 0. Only SOQL through `sf data query`: nothing is written.
Targets (counts per stage, quotes, reserved cars, leads) come from the data regions of scripts 2, 3 and 4 (the pipeline itself),
the old names and forbidden names from empresas.json and nomes.json. The baseline of the closed history was read on 2026-11-26.
"""
import argparse
import json
import os
import subprocess
import sys
from datetime import datetime, timezone

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(AQUI)), "scripts"))
import repor_dados as R  # noqa: E402  (same repo: region reader and file names)

REP_USER = "ricardofilipe@lobauto.com"
ADMIN_USER = "fabio@lobauto.com"
BASELINE = {"asset": 320, "case": 32, "workorder": 225, "contract": 3, "servicecontract": 4, "opp_fechadas": 10, "quotes_fechadas": 6, "contas_total_min": 29}
MAX_LINHAS = 20


class Verificador:
    def __init__(self, org):
        self.org = org
        self.pass_ = self.fail = self.warn = self.excecoes = 0

    def consulta(self, soql):
        linha = subprocess.list2cmdline(["sf", "data", "query", "--query", soql, "--target-org", self.org, "--json"])
        r = subprocess.run(linha, shell=True, capture_output=True, encoding="utf-8", errors="replace")
        try:
            d = json.loads(r.stdout[r.stdout.index("{"):])
        except ValueError:
            raise SystemExit("sf não respondeu a: %s\n%s" % (soql[:150], r.stderr[-300:]))
        if d.get("status") != 0:
            raise SystemExit("consulta falhou: %s\n%s" % (soql[:150], d.get("message")))
        return d["result"]["records"]

    def resultado(self, vid, texto, linhas, aviso=False):
        """Prints PASS (no offending rows), FAIL, or WARN when aviso is set."""
        if not linhas:
            self.pass_ += 1
            print("PASS %s %s" % (vid, texto))
            return
        marca = "WARN" if aviso else "FAIL"
        if aviso:
            self.warn += 1
        else:
            self.fail += 1
        print("%s %s %s (%d)" % (marca, vid, texto, len(linhas)))
        for l in linhas[:MAX_LINHAS]:
            print("     " + str(l))
        if len(linhas) > MAX_LINHAS:
            print("     ... e mais %d" % (len(linhas) - MAX_LINHAS))


def nif_valido(nif):
    """Portuguese NIF check digit: weights 9..2 on the first 8 digits, digit = 11 - (sum mod 11), 10 or 11 -> 0."""
    if not nif or len(nif) != 9 or not nif.isdigit():
        return False
    soma = sum(int(c) * p for c, p in zip(nif[:8], range(9, 1, -1)))
    d = 11 - soma % 11
    return int(nif[8]) == (0 if d >= 10 else d)


def alvos():
    """The target pipeline, derived from the regions of the build scripts."""
    frota = R.ler_regiao(R.ler(R.caminho(R.FICHEIROS["2"])), "frota")
    part = R.ler_regiao(R.ler(R.caminho(R.FICHEIROS["3"])), "particulares")
    leads = R.ler_regiao(R.ler(R.caminho(R.FICHEIROS["4"])), "leads")
    a = {"frota": {}, "part": {}, "quotes": {}, "leads_f": 0, "leads_p": 0, "reservado": 0}
    for r in frota:
        a["frota"][r["e"]] = a["frota"].get(r["e"], 0) + 1
        q = r["q"]
        if q:
            estado = "Accepted" if q["ac"] == "true" else ("In Review" if q["v"] == "pendente" else "Presented")
            a["quotes"][estado] = a["quotes"].get(estado, 0) + 1
            if q["ac"] == "true":
                a["reservado"] += sum(int(l[1]) for l in q["l"])
    for r in part:
        a["part"][r["e"]] = a["part"].get(r["e"], 0) + 1
        if r["v"] == "true":
            a["reservado"] += 1
    for r in leads:
        a["leads_f" if r["k"] == "f" else "leads_p"] += 1
    a["pendentes"] = sum(1 for r in frota if r["q"] and r["q"]["v"] == "pendente")
    a["n_frota"], a["n_part"] = len(frota), len(part)
    return a


def correr(org):
    v = Verificador(org)
    q = v.consulta
    empresas = json.loads(R.ler(R.caminho("empresas.json")))
    nomes = json.loads(R.ler(R.caminho("nomes.json")))
    atividades = R.ler_regiao(R.ler(R.caminho(R.FICHEIROS["5"])), "atividades")
    alvo = alvos()
    antigos_contas = sorted({a for e in empresas for a in (e["antigo"] or [])})
    prefixos = nomes["textos"]["prefixos_antigos"]
    esc = R.aspas

    # V01 deal names
    linhas = q("SELECT Id, Name FROM Opportunity WHERE Name LIKE '%-' OR Name LIKE '% '")
    ou = " OR ".join("Name LIKE '%s%%'" % p.replace("'", "\\'") for p in prefixos)
    linhas += q("SELECT Id, Name FROM Opportunity WHERE " + ou)
    v.resultado("V01", "nenhum nome de negócio acaba em '-' ou espaço, nem começa por um nome antigo", sorted({"%s | %s" % (r["Id"], r["Name"]) for r in linhas}))
    # V02, V03
    v.resultado("V02", "nenhum negócio aberto com data de fecho passada",
                ["%s | %s | %s" % (r["Name"], r["StageName"], r["CloseDate"]) for r in q("SELECT Id, Name, StageName, CloseDate FROM Opportunity WHERE IsClosed = FALSE AND CloseDate < TODAY")])
    v.resultado("V03", "nenhuma cotação apresentada ou em revisão expirada ou sem validade num negócio aberto",
                ["%s | %s | %s" % (r["Name"], r["Status"], r["ExpirationDate"]) for r in q("SELECT Id, Name, Status, ExpirationDate FROM Quote WHERE Status IN ('Presented','In Review') AND (ExpirationDate < TODAY OR ExpirationDate = NULL) AND Opportunity.IsClosed = FALSE")])
    # V04 stock per model
    contagem = {r["Product2Id"]: r["n"] for r in q("SELECT Product2Id, COUNT(Id) n FROM Asset WHERE EstadoDeStock__c = 'Em Stock' GROUP BY Product2Id")}
    v.resultado("V04", "por modelo, o stock guardado é igual às viaturas Em Stock",
                ["%s | guardado %s | real %s" % (r["Name"], int(r["ViaturasEmStock__c"]), contagem.get(r["Id"], 0))
                 for r in q("SELECT Id, Name, ViaturasEmStock__c FROM Product2 WHERE ViaturasEmStock__c != NULL") if int(r["ViaturasEmStock__c"]) != contagem.get(r["Id"], 0)])
    # V05
    v.resultado("V05a", "toda a viatura Reservada está na linha de um negócio aberto",
                ["%s | %s" % (r["Id"], r["Name"]) for r in q("SELECT Id, Name FROM Asset WHERE EstadoDeStock__c = 'Reservado' AND Id NOT IN (SELECT Viatura__c FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL)")])
    v.resultado("V05b", "toda a viatura numa linha de negócio aberto em Cotação, Negociação ou CPCV está Reservada ou Em Trânsito",
                ["%s | %s" % (r["Opportunity"]["Name"], r["Viatura__r"]["EstadoDeStock__c"]) for r in q(
                    "SELECT Id, Opportunity.Name, Viatura__r.EstadoDeStock__c FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL "
                    "AND Opportunity.StageName IN ('Proposta / Cotação','Negociação','CPCV') AND Viatura__r.EstadoDeStock__c NOT IN ('Reservado','Em Trânsito')")])
    reservadas = len(q("SELECT Id FROM Asset WHERE EstadoDeStock__c = 'Reservado'"))
    v.resultado("V05c", "viaturas Reservadas = %d (as linhas do pipeline)" % alvo["reservado"], [] if reservadas == alvo["reservado"] else ["reservadas %d, esperadas %d" % (reservadas, alvo["reservado"])])
    # V06 NIF
    contas = q("SELECT Id, Name, Type, NIF__c, IsPersonAccount FROM Account")
    mau, vistos = [], {}
    for r in contas:
        if r["Type"] == "Other":
            continue
        if not nif_valido(r["NIF__c"]):
            mau.append("%s | NIF %s inválido ou em branco" % (r["Name"], r["NIF__c"]))
        elif r["NIF__c"] in vistos:
            mau.append("%s | NIF %s repetido com %s" % (r["Name"], r["NIF__c"], vistos[r["NIF__c"]]))
        else:
            vistos[r["NIF__c"]] = r["Name"]
    v.resultado("V06", "todos os NIF válidos e únicos (contas do tipo Other ignoradas)", mau)
    # V07
    v.resultado("V07a", "emails de contactos e de contas de pessoa terminam em @exemplo.invalid",
                ["Contact | %s | %s" % (r["Name"], r["Email"]) for r in q("SELECT Id, Name, Email FROM Contact WHERE Email = NULL OR (NOT Email LIKE '%@exemplo.invalid')")]
                + ["Conta | %s | %s" % (r["Name"], r["PersonEmail"]) for r in q("SELECT Id, Name, PersonEmail FROM Account WHERE IsPersonAccount = TRUE AND (PersonEmail = NULL OR (NOT PersonEmail LIKE '%@exemplo.invalid'))")])
    falhas, excecoes = [], []
    for r in q("SELECT Id, Name, Email, IsConverted, ConvertedOpportunity.IsClosed FROM Lead WHERE Email = NULL OR (NOT Email LIKE '%@exemplo.invalid')"):
        fechado = r["IsConverted"] and r["ConvertedOpportunity"] and r["ConvertedOpportunity"]["IsClosed"]
        (excecoes if fechado else falhas).append("%s | %s | convertida=%s" % (r["Name"], r["Email"], r["IsConverted"]))
    v.excecoes = len(excecoes)
    for e in excecoes:
        print("EXCECAO V07b %s (lead convertida de negócio fechado, só de leitura)" % e)
    v.resultado("V07b", "emails das leads terminam em @exemplo.invalid (exceções declaradas à parte)", falhas)
    # V08
    proibidos = nomes["proibidos"]
    leads_abertas = q("SELECT Id, Name, Company FROM Lead WHERE IsConverted = FALSE")
    v.resultado("V08", "nenhuma lead de teste",
                ["%s | %s" % (r["Name"], r["Company"]) for r in leads_abertas
                 if r["Name"] in proibidos["leads"] or any(f in (r["Company"] or "") for f in proibidos["empresas"])])
    # V09
    atrasados = ["Lead | %s | %s" % (r["Name"], r["DataTestDrive__c"]) for r in q("SELECT Id, Name, DataTestDrive__c FROM Lead WHERE IsConverted = FALSE AND DataTestDrive__c < TODAY")]
    atrasados += ["Negócio | %s | %s" % (r["Name"], r["DataTestDrive__c"]) for r in q("SELECT Id, Name, DataTestDrive__c FROM Opportunity WHERE IsClosed = FALSE AND DataTestDrive__c < TODAY")]
    eventos = q("SELECT Id, WhoId, WhatId, StartDateTime FROM Event WHERE Subject = 'Test Drive' AND StartDateTime < TODAY")
    leads_ev = [e["WhoId"] for e in eventos if (e["WhoId"] or "").startswith("00Q")]
    opps_ev = [e["WhatId"] for e in eventos if (e["WhatId"] or "").startswith("006")]
    abertas_l = {r["Id"] for r in q("SELECT Id FROM Lead WHERE IsConverted = FALSE AND Id IN (%s)" % esc(leads_ev))} if leads_ev else set()
    abertas_o = {r["Id"] for r in q("SELECT Id FROM Opportunity WHERE IsClosed = FALSE AND Id IN (%s)" % esc(opps_ev))} if opps_ev else set()
    atrasados += ["Evento %s | %s" % (e["Id"], e["StartDateTime"]) for e in eventos if e["WhoId"] in abertas_l or e["WhatId"] in abertas_o]
    v.resultado("V09", "nenhum test drive no passado numa lead ou negócio aberto", atrasados)
    # V10 counts
    def agrupar(soql, campo):
        return {r[campo]: r["n"] for r in q(soql)}
    erros = []
    for tipo, esperado, nome in (("Frota_B2B", alvo["frota"], "frota"), ("Venda_B2C", alvo["part"], "particulares")):
        real = agrupar("SELECT StageName, COUNT(Id) n FROM Opportunity WHERE IsClosed = FALSE AND RecordType.DeveloperName = '%s' GROUP BY StageName" % tipo, "StageName")
        if real != esperado:
            erros.append("%s por fase: real %s, esperado %s" % (nome, real, esperado))
    real_q = agrupar("SELECT Status, COUNT(Id) n FROM Quote WHERE Opportunity.IsClosed = FALSE GROUP BY Status", "Status")
    if real_q != alvo["quotes"]:
        erros.append("cotações em negócios abertos: real %s, esperado %s" % (real_q, alvo["quotes"]))
    real_l = agrupar("SELECT RecordType.DeveloperName tipo, COUNT(Id) n FROM Lead WHERE IsConverted = FALSE GROUP BY RecordType.DeveloperName", "tipo")
    if real_l != {"Empresa_B2B": alvo["leads_f"], "Particular_B2C": alvo["leads_p"]}:
        erros.append("leads abertas: real %s, esperado frota %d e particulares %d" % (real_l, alvo["leads_f"], alvo["leads_p"]))
    v.resultado("V10", "contagens do pipeline (%d negócios de frota, %d de particulares, leads %d+%d)" % (alvo["n_frota"], alvo["n_part"], alvo["leads_f"], alvo["leads_p"]), erros)
    # V11
    erros = []
    encomendas = len(q("SELECT Id FROM Order"))
    pendentes = len(q("SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.Status = 'Pending'"))
    if encomendas:
        erros.append("encomendas: %d (esperava 0)" % encomendas)
    if pendentes != alvo["pendentes"]:
        erros.append("aprovações pendentes: %d (esperava %d)" % (pendentes, alvo["pendentes"]))
    v.resultado("V11", "0 encomendas de fábrica e %d aprovação pendente" % alvo["pendentes"], erros)
    # V12
    erros = []
    esperados = {"Frota_B2B": (REP_USER, "Pricebook B2B Grandes Frotas"), "Venda_B2C": (ADMIN_USER, "Stand Viaturas")}
    for r in q("SELECT Id, Name, RecordType.DeveloperName, Owner.Username, Pricebook2.Name FROM Opportunity WHERE IsClosed = FALSE"):
        dono, livro = esperados[r["RecordType"]["DeveloperName"]]
        if r["Owner"]["Username"] != dono or (r["Pricebook2"] or {}).get("Name") != livro:
            erros.append("%s | dono %s | livro %s" % (r["Name"], r["Owner"]["Username"], (r["Pricebook2"] or {}).get("Name")))
    donos_lead = {"Empresa_B2B": REP_USER, "Particular_B2C": ADMIN_USER}
    for r in q("SELECT Id, Name, RecordType.DeveloperName, Owner.Username FROM Lead WHERE IsConverted = FALSE"):
        if donos_lead.get(r["RecordType"]["DeveloperName"]) != r["Owner"]["Username"]:
            erros.append("lead %s | dono %s" % (r["Name"], r["Owner"]["Username"]))
    v.resultado("V12", "donos e livros de preços dos negócios e leads abertos", erros)
    # V13
    v.resultado("V13", "todo o negócio aberto de frota tem Decision Maker",
                [r["Name"] for r in q("SELECT Id, Name FROM Opportunity WHERE IsClosed = FALSE AND RecordType.DeveloperName = 'Frota_B2B' AND Id NOT IN (SELECT OpportunityId FROM OpportunityContactRole WHERE Role = 'Decision Maker')")])
    # V14
    erros = ["%s | Amount %s | ValorAceite %s" % (r["Name"], r["Amount"], r["ValorAceite__c"]) for r in q("SELECT Id, Name, Amount, ValorAceite__c FROM Opportunity WHERE IsClosed = FALSE AND EstadoDaProposta__c = 'Accepted'") if r["Amount"] != r["ValorAceite__c"]]
    erros += ["linha sem viatura em %s" % r["Opportunity"]["Name"] for r in q("SELECT Id, Opportunity.Name FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c = NULL AND Product2.Family LIKE 'Mercedes-Benz%'")]
    v.resultado("V14", "cotações aceites: ValorAceite = Amount e cada viatura da linha escolhida", erros)
    # V15 activities
    erros = []
    emails = q("SELECT Id, MessageIdentifier, RelatedToId FROM EmailMessage WHERE MessageIdentifier LIKE '<loba-demo-%@exemplo.invalid>'")
    abertos = {r["Id"] for r in q("SELECT Id FROM Opportunity WHERE IsClosed = FALSE")}
    if len(emails) != len(atividades["emails"]):
        erros.append("emails de demonstração: %d (esperava %d)" % (len(emails), len(atividades["emails"])))
    erros += ["email %s fora de um negócio aberto" % e["MessageIdentifier"] for e in emails if e["RelatedToId"] not in abertos]
    for r in atividades["reunioes"]:
        achados = q("SELECT Id, StartDateTime FROM Event WHERE Subject = '%s' AND OwnerId IN (SELECT Id FROM User WHERE Username = '%s') AND WhatId IN (SELECT Id FROM Opportunity WHERE IsClosed = FALSE)" % (r["a"].replace("'", "\\'"), REP_USER))
        agora = datetime.now(timezone.utc)
        bons = [e for e in achados if (datetime.strptime(e["StartDateTime"][:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc) < agora) == (r["q"] == "passada")]
        if len(achados) != 1 or len(bons) != 1:
            erros.append("reunião '%s': %d encontradas, %d no tempo certo (%s)" % (r["a"], len(achados), len(bons), r["q"]))
    for t in atividades["tarefas"]:
        if len(q("SELECT Id FROM Task WHERE Subject = '%s' AND IsClosed = FALSE AND ActivityDate >= TODAY" % t["a"].replace("'", "\\'"))) != 1:
            erros.append("tarefa '%s' não está aberta com data futura" % t["a"])
    erros += ["tarefa aberta atrasada: %s (%s)" % (r["Subject"], r["ActivityDate"]) for r in q("SELECT Id, Subject, ActivityDate FROM Task WHERE IsClosed = FALSE AND ActivityDate < TODAY AND TaskSubtype != 'Email'")]
    v.resultado("V15", "atividades: %d emails, reuniões (uma terminada, uma futura), tarefas abertas, nenhuma tarefa atrasada (as tarefas automáticas de email ficam de fora)" % len(atividades["emails"]), erros)
    # V16, V18 old names
    v.resultado("V16", "nenhuma conta com nome antigo",
                ["%s | %s" % (r["Id"], r["Name"]) for r in q("SELECT Id, Name FROM Account WHERE Name IN (%s)" % esc(antigos_contas))] if antigos_contas else [])
    erros = []
    for r in q("SELECT Id, Name, Account.Name FROM Opportunity WHERE IsClosed = TRUE"):
        if not r["Account"] or r["Account"]["Name"] in antigos_contas:
            erros.append("%s | conta %s" % (r["Name"], (r["Account"] or {}).get("Name")))
    v.resultado("V18", "negócios fechados ligados a contas existentes com o nome novo", erros)
    # V17 baseline
    erros = []
    for chave, soql in (("asset", "SELECT Id FROM Asset"), ("case", "SELECT Id FROM Case"), ("workorder", "SELECT Id FROM WorkOrder"), ("contract", "SELECT Id FROM Contract"),
                        ("servicecontract", "SELECT Id FROM ServiceContract"), ("opp_fechadas", "SELECT Id FROM Opportunity WHERE IsClosed = TRUE"),
                        ("quotes_fechadas", "SELECT Id FROM Quote WHERE Opportunity.IsClosed = TRUE")):
        n = len(q(soql))
        if n != BASELINE[chave]:
            erros.append("%s: %d (esperava %d)" % (chave, n, BASELINE[chave]))
    if len(contas) < BASELINE["contas_total_min"]:
        erros.append("contas: %d (mínimo %d)" % (len(contas), BASELINE["contas_total_min"]))
    v.resultado("V17", "histórico intocado (contagens iguais às de 2026-11-26)", erros)
    # V19 used cars (informational)
    v.resultado("V19", "nenhuma viatura usada em negócios abertos de frota", [
        "%s | %s" % (r["Opportunity"]["Name"], r["Viatura__r"]["Name"]) for r in q(
            "SELECT Opportunity.Name, Viatura__r.Name FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL "
            "AND Viatura__r.Condicao__c = 'Usado' AND Opportunity.RecordType.DeveloperName = 'Frota_B2B'")], aviso=True)
    print("TOTAL pass=%d fail=%d warn=%d excecoes=%d" % (v.pass_, v.fail, v.warn, v.excecoes))
    return 1 if v.fail else 0


def main():
    ap = argparse.ArgumentParser(description="Read-only checks of the Lobauto demo org.")
    ap.add_argument("--org", default="LobautoOrg")
    a = ap.parse_args()
    for fluxo in (sys.stdout, sys.stderr):
        if hasattr(fluxo, "reconfigure"):
            fluxo.reconfigure(encoding="utf-8")
    return correr(a.org)


if __name__ == "__main__":
    sys.exit(main())
