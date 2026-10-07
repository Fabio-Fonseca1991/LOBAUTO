import { LightningElement, api } from 'lwc';
import { FOTOS, fundoCss } from 'c/lobautoFotos';

/**
 * A pagina "Sobre nos" do site: quem e a Lobauto, o que faz (stand, oficina e
 * frotas) e onde fica, com o mapa do stand.
 *
 * O mapa e o do Google Maps embebido, que nao precisa de chave; o site confia
 * nesse endereco (CSP Trusted Site Google_Maps). O link "Abrir no Google Maps"
 * fica sempre a mostra, para quem tem o mapa bloqueado no navegador.
 */
export default class LobautoAboutPage extends LightningElement {
    // Uma linha por linha da morada; a primeira e o nome da empresa.
    @api morada = `Lobauto, S.A.
Estrada Nacional 10, km 32
2695-066 Bobadela`;
    @api telefone = '+351 210 000 000';
    @api email = 'geral@lobauto.pt';
    @api horario = 'Seg-Sex 9h-19h · Sáb 9h-13h';
    @api standUrl = '/veiculos';
    @api contactosUrl = '/contactos';
    @api frotasUrl = '/frota';

    // ---- Fotografias (em branco = so o degrade) ----
    @api heroImageUrl = FOTOS.bannerSobre;
    @api standImageUrl = FOTOS.standDesportivo;
    @api oficinaImageUrl = FOTOS.oficina;
    @api frotasImageUrl = FOTOS.frotas;

    // A fotografia passa para o CSS como custom property; sem ela fica o degrade.
    get estiloDaAbertura() {
        return `--ab-foto:${fundoCss(this.heroImageUrl) || 'none'}`;
    }

    estiloDaFoto(endereco) {
        return `--ab-foto:${fundoCss(endereco) || 'none'}`;
    }

    get linhasDaMorada() {
        return String(this.morada || '')
            .split('\n')
            .map((linha) => linha.trim())
            .filter((linha) => linha !== '')
            .map((linha, indice) => ({ chave: `linha-${indice}`, texto: linha }));
    }

    /** A morada para o mapa: as linhas sem o nome da empresa, separadas por virgulas. */
    get moradaParaOMapa() {
        const linhas = this.linhasDaMorada.map((linha) => linha.texto);
        return linhas.slice(1).join(', ') || linhas.join(', ');
    }

    get mapaUrl() {
        return `https://www.google.com/maps?q=${encodeURIComponent(this.moradaParaOMapa)}&output=embed`;
    }

    get abrirMapaUrl() {
        return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(this.moradaParaOMapa)}`;
    }

    get telefoneUrl() {
        return `tel:${String(this.telefone || '').replace(/[^+\d]/g, '')}`;
    }

    get emailUrl() {
        return `mailto:${this.email}`;
    }

    get servicos() {
        return [
            {
                chave: 'stand',
                titulo: 'Stand',
                texto: 'Mercedes-Benz novos e usados certificados, test drive quando lhe der jeito e financiamento à medida.',
                link: this.standUrl,
                acao: 'Ver modelos',
                estiloDaFoto: this.estiloDaFoto(this.standImageUrl)
            },
            {
                chave: 'oficina',
                titulo: 'Oficina',
                texto: 'Revisões, garantia e planos de manutenção Mercedes-Benz, com técnicos certificados pela marca.',
                link: this.contactosUrl,
                acao: 'Marcar revisão',
                estiloDaFoto: this.estiloDaFoto(this.oficinaImageUrl)
            },
            {
                chave: 'frotas',
                titulo: 'Frotas',
                texto: 'Ligeiros, comerciais e pesados para empresas, com compra, leasing ou renting e manutenção num só contrato.',
                link: this.frotasUrl,
                acao: 'Pedir proposta',
                estiloDaFoto: this.estiloDaFoto(this.frotasImageUrl)
            }
        ];
    }
}
