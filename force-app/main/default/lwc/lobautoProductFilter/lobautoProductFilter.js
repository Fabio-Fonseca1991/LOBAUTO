import { LightningElement, api } from 'lwc';

// A coluna de filtros do Catalogo. Nao guarda dados: recebe do pai as opcoes
// ("options") e o estado actual ("value"). A cada mudanca envia o estado
// completo no evento "filterchange"; o botao Limpar envia o evento "clear".
export default class LobautoProductFilter extends LightningElement {
    @api options;
    @api value;

    // "Todas" e a primeira opcao da Serie e guarda-se como texto vazio.
    get serieOptions() {
        return [{ label: 'Todas', value: '' }, ...this.options.series];
    }

    // Serve a pesquisa, as caixas de escolha e a Serie. O nome do filtro vem
    // do atributo data-name do campo que mudou.
    handleValueChange(event) {
        const filterName = event.target.dataset.name;
        this.sendFilters({ ...this.value, [filterName]: event.detail.value });
    }

    // Os campos de numero dao texto. Um campo vazio quer dizer "sem limite".
    handleNumberChange(event) {
        const filterName = event.target.dataset.name;
        const text = event.detail.value;
        let number = null;
        if (text !== '' && text !== null && text !== undefined) {
            number = Number(text);
        }
        this.sendFilters({ ...this.value, [filterName]: number });
    }

    handleClear() {
        this.dispatchEvent(new CustomEvent('clear'));
    }

    sendFilters(filters) {
        this.dispatchEvent(new CustomEvent('filterchange', { detail: filters }));
    }
}
