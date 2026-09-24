// Regras dos filtros do Catalogo. Sao funcoes simples, sem nada do LWC, para
// se poderem ler e testar sozinhas.

// O estado dos filtros quando nada esta escolhido. E uma funcao, e nao uma
// constante, para cada chamada dar listas novas que ninguem partilha.
export function emptyFilters() {
    return {
        searchTerm: '',
        families: [],
        priceMin: null,
        priceMax: null,
        tiposDeViatura: [],
        serie: '',
        segmentos: [],
        combustiveis: [],
        transmissoes: [],
        anos: [],
        potenciaMin: null,
        potenciaMax: null
    };
}

// Devolve so os produtos que passam em todos os filtros.
export function filterProducts(products, filters) {
    return products.filter((product) => matchesAllFilters(product, filters));
}

// As opcoes de cada filtro, tiradas dos produtos carregados. Assim o filtro
// nunca oferece um valor que nao tem nenhum produto.
export function buildFilterOptions(products) {
    return {
        families: distinctOptions(products, 'family'),
        tiposDeViatura: distinctOptions(products, 'tipoDeViatura'),
        series: distinctOptions(products, 'serie'),
        segmentos: distinctOptions(products, 'segmento'),
        combustiveis: distinctOptions(products, 'combustivel'),
        transmissoes: distinctOptions(products, 'transmissao'),
        anos: distinctOptions(products, 'anoModelo')
    };
}

// Dentro de um grupo basta um valor coincidir (OU). Entre grupos, todos tem
// de coincidir (E).
function matchesAllFilters(product, filters) {
    return (
        matchesSearch(product, filters.searchTerm) &&
        matchesOneOf(product.family, filters.families) &&
        isInRange(product.price, filters.priceMin, filters.priceMax) &&
        matchesOneOf(product.tipoDeViatura, filters.tiposDeViatura) &&
        matchesSerie(product.serie, filters.serie) &&
        matchesOneOf(product.segmento, filters.segmentos) &&
        matchesOneOf(product.combustivel, filters.combustiveis) &&
        matchesOneOf(product.transmissao, filters.transmissoes) &&
        matchesOneOf(asText(product.anoModelo), filters.anos) &&
        isInRange(product.potenciaCv, filters.potenciaMin, filters.potenciaMax)
    );
}

// O texto procura-se no nome e no codigo, sem ligar a maiusculas nem a
// acentos. Usa "includes", por isso simbolos como % ou ( contam como texto normal.
function matchesSearch(product, searchTerm) {
    const term = searchableText(searchTerm).trim();
    if (term === '') {
        return true;
    }
    const name = searchableText(product.name);
    const code = searchableText(product.productCode);
    return name.includes(term) || code.includes(term);
}

// O texto pronto a comparar: em minusculas e sem acentos, para "travoes"
// encontrar "Travões". O normalize('NFD') separa cada letra do seu acento
// (o "õ" passa a "o" + "~") e o replace apaga os acentos que ficaram soltos.
function searchableText(value) {
    return asText(value)
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '')
        .toLowerCase();
}

// Um grupo sem nada escolhido nao filtra nada.
function matchesOneOf(value, selectedValues) {
    if (selectedValues.length === 0) {
        return true;
    }
    return selectedValues.includes(value);
}

// "Todas" guarda-se como texto vazio.
function matchesSerie(value, selectedSerie) {
    if (isEmpty(selectedSerie)) {
        return true;
    }
    return value === selectedSerie;
}

// Os limites contam (maior ou igual, menor ou igual). Sem limites passa tudo;
// com um limite, um produto sem valor fica de fora.
function isInRange(value, min, max) {
    if (isEmpty(min) && isEmpty(max)) {
        return true;
    }
    if (isEmpty(value)) {
        return false;
    }
    if (!isEmpty(min) && value < min) {
        return false;
    }
    if (!isEmpty(max) && value > max) {
        return false;
    }
    return true;
}

// Os valores diferentes de um campo, em texto e por ordem alfabetica, no
// formato { label, value } que as caixas de escolha e a lista pedem.
function distinctOptions(products, fieldName) {
    const values = new Set();
    products.forEach((product) => {
        const value = asText(product[fieldName]);
        if (value !== '') {
            values.add(value);
        }
    });
    return Array.from(values)
        .sort((a, b) => a.localeCompare(b, 'pt'))
        .map((value) => ({ label: value, value: value }));
}

// Os anos chegam como numeros, mas as caixas de escolha trabalham com texto.
function asText(value) {
    if (isEmpty(value)) {
        return '';
    }
    return String(value);
}

function isEmpty(value) {
    return value === null || value === undefined || value === '';
}
