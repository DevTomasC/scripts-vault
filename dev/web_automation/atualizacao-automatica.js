/**
 * Atualiza a página sozinha. Cole no console do navegador (F12 > Console).
 * F8 liga e desliga. Para sair de vez: atualizacaoAutomatica.parar()
 *
 * Um console não consegue apertar F5: recarregar a página apagaria este script.
 * Então ele busca a página de novo a cada intervalo e troca só o <body>.
 * Funciona bem em páginas renderizadas pelo servidor (listas, painéis, filas).
 * Em apps que montam tudo com JavaScript (React, Vue...), o body vem quase vazio.
 */
(() => {
  const INTERVALO_SEGUNDOS = 5;
  const TECLA_ALTERNAR = "F8";

  // Colar de novo substitui a execução anterior, em vez de empilhar timers.
  window.atualizacaoAutomatica?.parar();

  let timer = null;

  async function atualizar() {
    try {
      const resposta = await fetch(location.href, { cache: "no-store", credentials: "include" });
      const html = await resposta.text();
      const novoBody = new DOMParser().parseFromString(html, "text/html").body;

      if (novoBody.innerHTML !== document.body.innerHTML) {
        document.body.innerHTML = novoBody.innerHTML;
        console.log(`[${new Date().toLocaleTimeString()}] conteúdo mudou`);
      }
    } catch (erro) {
      console.warn("falha ao atualizar:", erro);
    }
  }

  function ligar() {
    timer = setInterval(atualizar, INTERVALO_SEGUNDOS * 1000);
    console.log(`ativo (a cada ${INTERVALO_SEGUNDOS}s)`);
  }

  function desligar() {
    clearInterval(timer);
    timer = null;
    console.log("pausado");
  }

  function aoPressionar(evento) {
    if (evento.key === TECLA_ALTERNAR) {
      timer ? desligar() : ligar();
    }
  }

  function parar() {
    clearInterval(timer);
    window.removeEventListener("keydown", aoPressionar);
    delete window.atualizacaoAutomatica;
  }

  window.addEventListener("keydown", aoPressionar);
  window.atualizacaoAutomatica = { parar };

  console.log(`${TECLA_ALTERNAR} liga/desliga a atualização automática.`);
})();
