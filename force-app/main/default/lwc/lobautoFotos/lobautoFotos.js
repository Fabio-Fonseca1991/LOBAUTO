/**
 * As fotografias do site, num so sitio.
 *
 * Sao fotografias do Unsplash (licenca gratuita), pedidas pelo endereco, como as
 * fotografias das viaturas: nada fica guardado no org. Cada pagina deixa trocar
 * a fotografia numa propriedade do Experience Builder; estas sao as de origem.
 *
 * O "w=" pede ao Unsplash a largura certa: 1600 px para os banners, 800 px para
 * os cartoes, para o site nao descarregar fotografias enormes.
 */
const UNSPLASH = 'https://images.unsplash.com/photo-';
const BANNER = '?w=1600&q=70&fm=jpg&fit=crop';
const CARTAO = '?w=800&q=70&fm=jpg&fit=crop';

export const FOTOS = {
    // Banners
    bannerStand: `${UNSPLASH}1624749934381-9cf27499be12${BANNER}`, // farol de um Mercedes prateado
    bannerFrota: `${UNSPLASH}1765461734605-34657fa04db2${BANNER}`, // carrinha Mercedes escura de luzes acesas
    bannerSobre: `${UNSPLASH}1771340042944-0136047b3c3e${BANNER}`, // um concessionario Mercedes-Benz

    // Cartoes
    stand: `${UNSPLASH}1748569748174-33f4ba3ddcdf${CARTAO}`, // Classe C a noite
    standDesportivo: `${UNSPLASH}1617814065893-00757125efab${CARTAO}`, // Mercedes-AMG GT
    oficina: `${UNSPLASH}1771340012319-0b4fca008b54${CARTAO}`, // mecanico numa oficina
    frotas: `${UNSPLASH}1688619103602-35c5b27a6619${CARTAO}` // Sprinter branca na estrada
};

/**
 * Transforma um endereco num valor de CSS: url('...').
 * As aspas e a barra invertida sao removidas para o endereco nao poder fechar
 * o url(...) e injectar outra regra. Sem endereco devolve '' (sem fotografia).
 */
export function fundoCss(endereco) {
    const limpo = String(endereco || '')
        .trim()
        .replace(/['"\\]/g, '');
    return limpo ? `url('${limpo}')` : '';
}
