import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getProducts from '@salesforce/apex/LobautoProductExplorerController.getProducts';
import { emptyFilters, filterProducts, buildFilterOptions } from './productFilters';

// Quantos cartoes cabem numa pagina da grelha.
const PAGE_SIZE = 12;

// O separador Catalogo. Carrega os produtos uma vez e junta as tres colunas:
// filtros, grelha e detalhe. Guarda os filtros, a pagina e o produto escolhido.
export default class LobautoProductExplorer extends NavigationMixin(LightningElement) {
    products = [];
    filterOptions = buildFilterOptions([]);
    filters = emptyFilters();
    pageNumber = 1;
    selectedProductId = null;
    isLoading = true;
    errorMessage = '';

    @wire(getProducts)
    receiveProducts({ data, error }) {
        if (data) {
            this.products = data;
            this.filterOptions = buildFilterOptions(data);
            this.errorMessage = '';
            this.isLoading = false;
        } else if (error) {
            this.products = [];
            this.errorMessage = readErrorMessage(error);
            this.isLoading = false;
        }
    }

    get filteredProducts() {
        return filterProducts(this.products, this.filters);
    }

    get resultLabel() {
        if (this.isLoading) {
            return 'Produtos';
        }
        const count = this.filteredProducts.length;
        if (count === 1) {
            return '1 produto';
        }
        return `${count} produtos`;
    }

    get hasResults() {
        return this.filteredProducts.length > 0;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.filteredProducts.length / PAGE_SIZE));
    }

    get pageLabel() {
        return `Página ${this.pageNumber} de ${this.totalPages}`;
    }

    get isFirstPage() {
        return this.pageNumber === 1;
    }

    get isLastPage() {
        return this.pageNumber >= this.totalPages;
    }

    // Os cartoes da pagina actual, cada um a saber se e o escolhido.
    get pageTiles() {
        const start = (this.pageNumber - 1) * PAGE_SIZE;
        const pageProducts = this.filteredProducts.slice(start, start + PAGE_SIZE);
        return pageProducts.map((product) => ({
            id: product.id,
            product: product,
            isSelected: product.id === this.selectedProductId
        }));
    }

    // Procura na lista completa, e nao so na filtrada: o produto escolhido
    // continua no detalhe mesmo que um filtro esconda o cartao.
    get selectedProduct() {
        return this.products.find((product) => product.id === this.selectedProductId);
    }

    handleFilterChange(event) {
        this.filters = event.detail;
        this.pageNumber = 1;
    }

    handleClearFilters() {
        this.filters = emptyFilters();
        this.pageNumber = 1;
    }

    handleProductSelect(event) {
        this.selectedProductId = event.detail;
        this.showDetailIfHidden();
    }

    // Num ecra pequeno o detalhe pode estar fora da vista: acima, depois de
    // descer na grelha, ou abaixo, quando as colunas ficam empilhadas. Nesse
    // caso a pagina desliza ate ele. O Lightning ja desconta a barra do topo.
    showDetailIfHidden() {
        const detail = this.template.querySelector('c-lobauto-product-detail');
        const top = detail.getBoundingClientRect().top;
        if (top < 0 || top > window.innerHeight) {
            detail.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }
    }

    handlePreviousPage() {
        this.pageNumber = this.pageNumber - 1;
    }

    handleNextPage() {
        this.pageNumber = this.pageNumber + 1;
    }

    // Abre a lista normal de Produtos, para quem precisar das vistas de lista.
    handleViewList() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Product2',
                actionName: 'list'
            },
            state: {
                filterName: 'AllProducts'
            }
        });
    }
}

// A mensagem de erro que vem do Apex, ou uma mensagem generica.
function readErrorMessage(error) {
    if (error && error.body && error.body.message) {
        return error.body.message;
    }
    return 'Não foi possível carregar os produtos.';
}
