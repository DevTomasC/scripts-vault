#!/usr/bin/env node
"use strict";

//________________________________________
// 1. IMPORTAÇÕES E CONFIGURAÇÕES
//
// Dependências, caminhos e valores padrão do assistente.
//________________________________________

const { randomBytes } = require("node:crypto");
const {
  existsSync,
  readFileSync,
  writeFileSync,
  renameSync,
  rmSync,
  statSync,
  lstatSync,
  mkdtempSync,
  mkdirSync,
  readdirSync,
  cpSync,
} = require("node:fs");
const { join, dirname } = require("node:path");
const { tmpdir } = require("node:os");
const { execFileSync, spawn } = require("node:child_process");
const { createServer } = require("node:net");
const {
  createInterface,
  emitKeypressEvents,
  cursorTo,
  clearLine,
} = require("node:readline");
const { Writable } = require("node:stream");

//________________________________________
// REPOSITÓRIO DOS TEMPLATES
// O endereço não fica no código: é perguntado ao iniciar (ou lido da variável
// de ambiente GESI_REPOSITORIO). Nesta V1 não há seleção de branches.
// Use SSH ou o gerenciador de credenciais do Git, sem tokens na URL.
//________________________________________
let REPOSITORIO_TEMPLATES = process.env.GESI_REPOSITORIO || "";
const BRANCH_TEMPLATE = "main";

function arquivosDoProjeto(raiz) {
  return {
    ambiente: join(raiz, "backend", ".env"),
    exemplo: join(raiz, "backend", ".env.example"),
    backend: join(raiz, "backend", "package.json"),
    frontend: join(raiz, "frontend", "package.json"),
    travaBackend: join(raiz, "backend", "package-lock.json"),
    travaFrontend: join(raiz, "frontend", "package-lock.json"),
    configuracaoFrontend: join(
      raiz,
      "frontend",
      "src",
      "lib",
      "configuracao.ts",
    ),
    composeLocal: join(raiz, "docker-compose.local.yml"),
    composeServidor: join(raiz, "docker-compose.server.yml"),
  };
}

// Valores sugeridos nas perguntas. As portas internas dos containers não mudam.
const padroes = {
  portaFrontend: "4444",
  portaBackend: "3333",
  portaPostgres: "5432",
};

//________________________________________
// 2. IDENTIDADE VISUAL DO CLI
//
// Altere aqui as cores, o banner, os resumos e os próximos passos.
//________________________________________

const usarCores = Boolean(
  process.stdout.isTTY &&
  !("NO_COLOR" in process.env) &&
  process.env.TERM !== "dumb",
);
// Verde neon no destaque; azul marinho nas faixas de título (ANSI padrão como fallback).
const cores = {
  destaque: "1;92",
  titulo: "1;97;44",
  suave: "2",
  sucesso: "92",
  aviso: "33",
  erro: "31",
};
if (/truecolor|24bit/i.test(process.env.COLORTERM || "")) {
  cores.destaque = "1;38;2;57;255;20";
  cores.titulo = "1;38;2;57;255;20;48;2;0;31;63";
}
const CANCELADO = Symbol("cancelado");
const largura = () => Math.max(1, (process.stdout.columns || 80) - 6);
const colorir = (estilo, texto) =>
  usarCores ? `\x1b[${cores[estilo]}m${texto}\x1b[0m` : texto;

function linhas(texto, limite = largura()) {
  // Quebra inclusive caminhos e comandos longos, sem truncar seu conteúdo.
  return String(texto)
    .split("\n")
    .flatMap((linha) => {
      const partes = [];
      let restante = Array.from(linha);
      while (restante.length > limite) {
        let corte = restante.slice(0, limite + 1).lastIndexOf(" ");
        if (corte <= 0) corte = limite;
        partes.push(restante.slice(0, corte).join(""));
        restante = restante.slice(corte + (restante[corte] === " " ? 1 : 0));
      }
      return [...partes, restante.join("")];
    })
    .join("\n");
}

function mensagem(simbolo, texto, estilo = "suave") {
  console.log(
    colorir(
      estilo,
      linhas(texto)
        .split("\n")
        .map((linha, i) => `${i ? "│" : simbolo}  ${linha}`)
        .join("\n"),
    ),
  );
}

function abertura() {
  const banner = [
    " ██████╗ ███████╗███████╗██╗",
    "██╔════╝ ██╔════╝██╔════╝██║",
    "██║  ███╗█████╗  ███████╗██║",
    "██║   ██║██╔══╝  ╚════██║██║",
    "╚██████╔╝███████╗███████║██║",
    " ╚═════╝ ╚══════╝╚══════╝╚═╝",
  ];
  console.log(
    "\n" + colorir("destaque", largura() >= 27 ? banner.join("\n") : "GESI"),
  );
  console.log(
    colorir(
      "suave",
      linhas("GESI FRAMEWORK · Não reinvente a roda, adapte-a!"),
    ) + "\n",
  );
  mensagem("┌", "✦ GESI CLI · novo projeto", "destaque");
}

function etapa(numero, titulo) {
  console.log(colorir("suave", "│"));
  mensagem("◇", `${numero}/3 ${titulo}`, "destaque");
}

// Caixas usam apenas texto sem ANSI internamente para manter o alinhamento.
function caixa(titulo, texto) {
  const conteudo = linhas(texto).split("\n");
  const tamanho = Math.min(
    largura(),
    Math.max(...conteudo.map((linha) => Array.from(linha).length)),
  );
  mensagem("◇", titulo, "titulo");
  console.log(colorir("suave", `╭─${"─".repeat(tamanho)}─╮`));
  for (const linha of conteudo) {
    console.log(
      `│ ${linha}${" ".repeat(Math.max(0, tamanho - Array.from(linha).length))} │`,
    );
  }
  console.log(colorir("suave", `╰─${"─".repeat(tamanho)}─╯`));
}

function resumo(dados, titulo = "Configuração do projeto") {
  const itens = [
    ["Projeto", dados.nome],
    ["Template", BRANCH_TEMPLATE],
    ["Banco", dados.banco],
    ["Frontend", `http://localhost:${dados.portaFrontend}`],
    ["Backend", `http://localhost:${dados.portaBackend}`],
    ["PostgreSQL", `localhost:${dados.portaPostgres}`],
  ];
  const compacto = largura() < 52;
  caixa(
    titulo,
    itens
      .map(([rotulo, valor]) =>
        compacto ? `${rotulo}\n${valor}` : `${rotulo.padEnd(12)} ${valor}`,
      )
      .join("\n"),
  );
}

function proximosPassos(destino) {
  const compose =
    "docker compose -f docker-compose.local.yml --env-file backend/.env";
  const passos = [
    ["Entre no projeto criado", `cd "${destino}"`],
    [
      "Instale as dependências",
      "(cd backend && npm ci) && (cd frontend && npm ci)",
    ],
    ["Construa a API", `${compose} build backend`],
    ["Inicie o banco", `${compose} up -d postgres`],
    [
      "Aplique as migrations",
      `${compose} run --rm backend node ace migration:run`,
    ],
    ["Inicie a API", `${compose} up -d backend`],
    ["Em outro terminal, inicie o frontend", "cd frontend && npm run dev"],
  ];
  caixa(
    "Próximos passos · na raiz do projeto",
    passos
      .map(([titulo, comando], i) => `${i + 1}. ${titulo}\n${comando}`)
      .join("\n\n"),
  );
  mensagem(
    "●",
    "Revise a integração Keycloak em backend/.env e configure as URLs do cliente no servidor de autenticação.",
  );
}

//________________________________________
// 3. PERGUNTAS E INTERAÇÃO
//
// readline cuida da edição de texto. Cada pergunta fecha sua própria interface.
//________________________________________

// A saída silenciosa impede que readline exiba a senha, inclusive durante colagens.
function lerResposta(pergunta, ocultar = false) {
  const saida = new Writable({
    write(texto, codificacao, concluir) {
      if (!ocultar) process.stdout.write(texto);
      concluir();
    },
  });
  saida.columns = process.stdout.columns;
  const terminal = createInterface({
    input: process.stdin,
    output: saida,
    terminal: true,
  });
  mensagem("◆", pergunta, "titulo");
  if (ocultar) {
    mensagem("│", "Entrada oculta · Enter gera uma senha segura");
    process.stdout.write("│  ");
  }
  return new Promise((resolver, rejeitar) => {
    terminal.once("SIGINT", () => rejeitar(CANCELADO));
    terminal.once("close", () => rejeitar(CANCELADO));
    terminal.question(ocultar ? "" : "│  ", resolver);
  }).finally(() => {
    terminal.close();
    saida.end();
    if (ocultar) console.log(colorir("suave", "••••••••"));
  });
}

async function perguntar(pergunta, sugestao, validar, ocultar = false) {
  while (true) {
    const titulo = sugestao ? `${pergunta} [${sugestao}]` : pergunta;
    const resposta = (await lerResposta(titulo, ocultar)).trim() || sugestao;
    try {
      validar(resposta);
      return resposta;
    } catch (erro) {
      mensagem("▲", erro.message, "aviso");
    }
  }
}

// As confirmações começam em Não. Setas alternam; Enter confirma.
async function confirmar(pergunta = "Aplicar estas configurações?") {
  if (process.env.TERM === "dumb") {
    const valor = await perguntar(`${pergunta} (s/n)`, "n", (entrada) => {
      exigir(/^(s(im)?|n(ão|ao)?)$/i.test(entrada), "Responda s ou n.");
    });
    return /^s/i.test(valor);
  }
  mensagem("◆", pergunta, "titulo");
  let selecionado = false;
  function desenhar() {
    cursorTo(process.stdout, 0);
    clearLine(process.stdout, 0);
    process.stdout.write(
      colorir(
        "destaque",
        selecionado ? "│  ● 1. Sim / ○ 2. Não" : "│  ○ 1. Sim / ● 2. Não",
      ),
    );
  }
  emitKeypressEvents(process.stdin);
  const modoAnterior = process.stdin.isRaw;
  process.stdin.setRawMode(true);
  process.stdin.resume();
  desenhar();
  return new Promise((resolver, rejeitar) => {
    function finalizar(erro, valor) {
      process.stdin.removeListener("keypress", tecla);
      process.stdin.removeListener("end", cancelar);
      process.stdin.setRawMode(Boolean(modoAnterior));
      process.stdin.pause();
      console.log();
      if (erro) rejeitar(erro);
      else resolver(valor);
    }
    function cancelar() {
      finalizar(CANCELADO);
    }
    function tecla(texto, chave = {}) {
      if (chave.ctrl && ["c", "d"].includes(chave.name)) return cancelar();
      if (chave.name === "return") return finalizar(null, selecionado);
      if (["left", "right", "up", "down", "tab"].includes(chave.name))
        selecionado = !selecionado;
      else if (texto === "1" || texto?.toLowerCase() === "s")
        selecionado = true;
      else if (texto === "2" || texto?.toLowerCase() === "n")
        selecionado = false;
      else return;
      desenhar();
    }
    process.stdin.on("keypress", tecla);
    process.stdin.once("end", cancelar);
  });
}

async function perguntarPorta(rotulo, sugestao, outrasPortas) {
  const valor = await perguntar(rotulo, sugestao, (entrada) => {
    const numero = validarPorta(entrada, rotulo);
    exigir(
      !outrasPortas.includes(numero),
      "As três portas publicadas precisam ser diferentes.",
    );
  });
  return validarPorta(valor, rotulo);
}

async function resolverConflitoDePorta(rotulo, portaInicial, outrasPortas) {
  let porta = portaInicial;
  while (true) {
    const impedimento = await verificarPorta(porta);
    if (!impedimento) return porta;
    mensagem(
      "▲",
      impedimento === "EADDRINUSE"
        ? `A porta ${porta} está ocupada por ${identificarProcesso(porta)}.`
        : `O sistema não permite usar a porta ${porta} (acesso negado).`,
      "aviso",
    );
    mensagem(
      "●",
      impedimento === "EADDRINUSE"
        ? "Escolher outra porta muda a URL local; liberar a porta exige parar o processo fora do CLI."
        : "Escolha outra porta. Se todas forem recusadas, verifique as permissões de rede do terminal.",
    );
    const nova = await perguntar(
      `Nova porta para ${rotulo} (Enter cancela)`,
      "",
      (entrada) => {
        if (!entrada) return;
        const numero = validarPorta(entrada, rotulo);
        exigir(
          !outrasPortas.includes(numero),
          "As três portas publicadas precisam ser diferentes.",
        );
      },
    );
    if (!nova) throw CANCELADO;
    porta = validarPorta(nova, rotulo);
  }
}

// Para adicionar perguntas ou mudar sua ordem, edite esta função.
async function coletarDados(nome, arquivos) {
  let portaFrontend = await perguntarPorta(
    "Porta do frontend",
    padroes.portaFrontend,
    [],
  );
  let portaBackend = await perguntarPorta(
    "Porta do backend",
    padroes.portaBackend,
    [portaFrontend],
  );
  const sugestaoBanco = nome.replace(/-/g, "_");
  const banco = await perguntar("Banco PostgreSQL", sugestaoBanco, (valor) =>
    validarBanco(valor, "Banco"),
  );
  const usuario = await perguntar(
    "Usuário PostgreSQL",
    sugestaoBanco,
    (valor) => validarBanco(valor, "Usuário"),
  );
  const senhaGerada = randomBytes(24).toString("base64url");
  const senhaInformada = await perguntar(
    "Senha PostgreSQL",
    "gerar",
    (valor) => {
      if (valor !== "gerar") validarSenha(valor);
    },
    true,
  );
  const senha = senhaInformada === "gerar" ? senhaGerada : senhaInformada;
  validarSenha(senha);
  let portaPostgres = await perguntarPorta(
    "Porta publicada do PostgreSQL",
    padroes.portaPostgres,
    [portaFrontend, portaBackend],
  );
  exigir(
    new Set([portaFrontend, portaBackend, portaPostgres]).size === 3,
    "As três portas publicadas precisam ser diferentes.",
  );
  portaFrontend = await resolverConflitoDePorta("frontend", portaFrontend, [
    portaBackend,
    portaPostgres,
  ]);
  portaBackend = await resolverConflitoDePorta("backend", portaBackend, [
    portaFrontend,
    portaPostgres,
  ]);
  portaPostgres = await resolverConflitoDePorta("PostgreSQL", portaPostgres, [
    portaFrontend,
    portaBackend,
  ]);
  const urlRealm = await perguntar(
    "URL do realm Keycloak (ex.: https://auth.exemplo.com/realms/meu-realm)",
    "",
    (valor) => {
      exigir(valor, "Informe a URL do realm Keycloak.");
      validarUrlKeycloak(valor);
    },
  );
  const dominioCookie = await perguntar(
    "Domínio do cookie de sessão (ex.: .exemplo.com; Enter pula)",
    "",
    validarDominioCookie,
  );
  const keycloak = await configurarKeycloak(arquivos);
  return {
    urlRealm,
    dominioCookie,
    nome,
    banco,
    usuario,
    senha,
    portaFrontend,
    portaBackend,
    portaPostgres,
    keycloak,
  };
}

//________________________________________
// 4. VALIDAÇÕES
//
// Regras dos nomes, credenciais e portas; mensagens aparecem no próprio prompt.
//________________________________________

function exigir(condicao, mensagem) {
  if (!condicao) throw new Error(mensagem);
}

function validarNome(nome) {
  exigir(
    /^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$/.test(nome) && nome.length <= 48,
    "Use um nome com até 48 caracteres: letras minúsculas, números e hífens; comece com letra.",
  );
  return nome;
}

function validarBanco(valor, rotulo) {
  exigir(
    /^[a-z][a-z0-9_]{0,62}$/.test(valor),
    `${rotulo}: use até 63 letras minúsculas, números ou _. Comece com letra.`,
  );
  return valor;
}

function validarPorta(valor, rotulo) {
  const numero = Number(valor);
  exigir(
    /^\d+$/.test(valor) && numero >= 1 && numero <= 65535,
    `${rotulo}: informe uma porta entre 1 e 65535.`,
  );
  return numero;
}

function validarSenha(valor) {
  exigir(
    /^[A-Za-z0-9_!@%+=.,:-]{12,128}$/.test(valor),
    "Senha inválida: use 12 a 128 caracteres sem espaços, aspas, $, # ou quebras de linha.",
  );
}

function validarUrlKeycloak(valor) {
  let url;
  try {
    url = new URL(valor);
  } catch {
    throw new Error("Informe uma URL HTTP ou HTTPS válida para o Keycloak.");
  }
  exigir(
    ["http:", "https:"].includes(url.protocol) &&
      !url.username &&
      !url.password &&
      !url.search &&
      !url.hash &&
      !/[\s"'#$]/.test(valor),
    "Use uma URL HTTP ou HTTPS sem credenciais, parâmetros, espaços ou fragmentos.",
  );
  return valor;
}

function validarDominioCookie(valor) {
  if (!valor) return;
  exigir(
    /^\.?[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$/.test(valor),
    "Use um domínio como .exemplo.com ou exemplo.com.",
  );
}

function validarIdentificadorKeycloak(valor) {
  exigir(
    /^[A-Za-z0-9._-]+$/.test(valor),
    "Use letras, números, ponto, hífen ou sublinhado para o identificador Keycloak.",
  );
  return valor;
}

//________________________________________
// 5. INTEGRAÇÃO COM GITLAB
//
// O Git utiliza SSH ou o gerenciador de credenciais já configurado na máquina.
// Nunca mostramos a URL nem a saída bruta de erros, que podem conter segredos.
//________________________________________

function verificarGit() {
  try {
    execFileSync("git", ["--version"], { stdio: "ignore", timeout: 5000 });
  } catch {
    throw new Error(
      "Git não está disponível. Instale o Git e confira se ele está no PATH.",
    );
  }
  exigir(
    REPOSITORIO_TEMPLATES,
    "Informe o endereço Git do template.",
  );
  validarRepositorio(REPOSITORIO_TEMPLATES);
}

function validarRepositorio(valor) {
  exigir(valor, "Informe o endereço Git do template.");
  exigir(
    !valor.startsWith("-") && !/[\s\0]/.test(valor),
    "Endereço inválido: não pode começar com - nem ter espaços.",
  );
  if (/^https?:\/\//i.test(valor)) {
    let url;
    try {
      url = new URL(valor);
    } catch {
      throw new Error("Endereço HTTP(S) inválido.");
    }
    exigir(
      !url.username && !url.password && !url.search && !url.hash,
      "Não inclua credenciais ou tokens na URL. Utilize a autenticação nativa do Git.",
    );
  }
  return valor;
}

// Pergunta o repositório, a menos que já venha de GESI_REPOSITORIO.
async function solicitarRepositorio() {
  if (REPOSITORIO_TEMPLATES) return;
  REPOSITORIO_TEMPLATES = await perguntar(
    "Endereço Git do template (SSH ou HTTPS, sem token)",
    "",
    validarRepositorio,
  );
}

function erroDeClonagem(diagnostico) {
  if (
    /remote branch .* not found|couldn't find remote ref|not a valid ref/i.test(
      diagnostico,
    )
  ) {
    return new Error(
      `A branch ${BRANCH_TEMPLATE} não existe no repositório configurado.`,
    );
  }
  if (
    /authentication failed|permission denied|could not read username|terminal prompts disabled|access denied|HTTP.*401|HTTP.*403/i.test(
      diagnostico,
    )
  ) {
    return new Error(
      "Falha de autenticação no GitLab. Confira seu acesso SSH ou gerenciador de credenciais do Git.",
    );
  }
  return new Error(
    "Não foi possível clonar o template. Confira o endereço, a conexão e o acesso ao repositório privado.",
  );
}

//________________________________________
// 6. CLONAGEM DO TEMPLATE
//
// Só baixa template-completo. O destino fica dentro de uma preparação privada.
// O processo é assíncrono para permitir Ctrl+C e progresso durante o trabalho real.
//________________________________________

function clonarTemplate(destino) {
  mensagem("◌", `Clonando ${BRANCH_TEMPLATE}…`, "destaque");
  return new Promise((resolver, rejeitar) => {
    const git = spawn(
      "git",
      [
        "clone",
        "--branch",
        BRANCH_TEMPLATE,
        "--single-branch",
        "--depth",
        "1",
        "--",
        REPOSITORIO_TEMPLATES,
        destino,
      ],
      { stdio: ["inherit", "ignore", "pipe"] },
    );
    let diagnostico = "";
    let cancelado = false;
    let encerramento;
    let quadro = 0;
    const animar = process.stdout.isTTY && process.env.TERM !== "dumb";
    const quadros = ["◐", "◓", "◑", "◒"];
    const progresso = animar
      ? setInterval(() => {
          cursorTo(process.stdout, 0);
          clearLine(process.stdout, 0);
          process.stdout.write(
            colorir(
              "destaque",
              `${quadros[quadro++ % quadros.length]}  Clonando template…`,
            ),
          );
        }, 120)
      : null;
    function cancelar() {
      cancelado = true;
      git.kill("SIGTERM");
      encerramento = setTimeout(() => git.kill("SIGKILL"), 2000);
      encerramento.unref();
    }
    function limpar() {
      clearInterval(progresso);
      clearTimeout(encerramento);
      process.removeListener("SIGINT", cancelar);
      process.removeListener("SIGTERM", cancelar);
      if (animar) {
        cursorTo(process.stdout, 0);
        clearLine(process.stdout, 0);
      }
    }
    process.once("SIGINT", cancelar);
    process.once("SIGTERM", cancelar);
    git.stderr.on("data", (texto) => {
      diagnostico = (diagnostico + texto.toString()).slice(-8192);
    });
    git.once("error", () => {
      // O evento close sempre sucede error; esperamos o processo encerrar antes de limpar os arquivos.
      diagnostico = "Não foi possível executar o Git.";
    });
    git.once("close", (codigo, sinal) => {
      limpar();
      if (cancelado || sinal === "SIGINT") rejeitar(CANCELADO);
      else if (codigo !== 0) rejeitar(erroDeClonagem(diagnostico));
      else {
        mensagem("✓", "Template clonado!", "sucesso");
        resolver();
      }
    });
  });
}

//________________________________________
// 7. PERSONALIZAÇÃO DOS ARQUIVOS
//
// Convenções originais do template. Todas as alterações ficam na preparação.
//________________________________________

function ler(caminho) {
  exigir(existsSync(caminho), `Arquivo necessário não encontrado: ${caminho}`);
  return readFileSync(caminho, "utf8");
}

function substituirUnico(conteudo, antigo, novo, descricao) {
  const partes = conteudo.split(antigo);
  exigir(
    partes.length === 2,
    `Identificador inesperado em ${descricao}. Nenhum arquivo foi alterado.`,
  );
  return partes[0] + novo + partes[1];
}

function definirVariavel(conteudo, chave, valor, descricao, criar = false) {
  const linha = new RegExp(`^${chave}=.*$`, "gm");
  const ocorrencias = [...conteudo.matchAll(linha)];
  exigir(
    ocorrencias.length <= 1,
    `Variável ${chave} duplicada em ${descricao}.`,
  );
  if (!ocorrencias.length) {
    exigir(criar, `Variável ${chave} ausente em ${descricao}.`);
    return `${conteudo.trimEnd()}\n${chave}=${valor}\n`;
  }
  return conteudo.replace(linha, () => `${chave}=${valor}`);
}

// Grava o plano com temporários. Se uma gravação falhar, restaura os arquivos anteriores.
function gravarPlano(plano, arquivos) {
  const gravados = [];
  const temporariosCriados = new Set();
  try {
    for (const [caminho, conteudo] of plano) {
      exigir(
        !existsSync(caminho) || caminho !== arquivos.ambiente,
        "backend/.env já existe. Não foi sobrescrito.",
      );
      const temporario = `${caminho}.gesi-temporario`;
      exigir(
        !existsSync(temporario),
        `Arquivo temporário já existe: ${temporario}`,
      );
      const modo = existsSync(caminho) ? statSync(caminho).mode : 0o600;
      writeFileSync(temporario, conteudo, { flag: "wx", mode: modo });
      temporariosCriados.add(temporario);
      const anterior = existsSync(caminho) ? ler(caminho) : null;
      renameSync(temporario, caminho);
      temporariosCriados.delete(temporario);
      gravados.push([caminho, anterior]);
    }
  } catch (erro) {
    for (const [caminho, anterior] of gravados.reverse()) {
      if (anterior === null) rmSync(caminho);
      else writeFileSync(caminho, anterior);
    }
    for (const temporario of temporariosCriados) {
      if (existsSync(temporario)) rmSync(temporario);
    }
    throw erro;
  }
}

// Testa a disponibilidade abrindo e fechando um socket local; não encerra processos.
function verificarPorta(porta) {
  return new Promise((resolver, rejeitar) => {
    const servidor = createServer();
    servidor.once("error", (erro) => {
      if (["EADDRINUSE", "EACCES", "EPERM"].includes(erro.code))
        resolver(erro.code);
      else
        rejeitar(
          new Error(
            `Não foi possível verificar a porta ${porta}: ${erro.message}`,
          ),
        );
    });
    servidor.listen(porta, "127.0.0.1", () =>
      servidor.close(() => resolver(null)),
    );
  });
}

function identificarProcesso(porta) {
  try {
    if (process.platform === "win32") {
      const comando = `(Get-NetTCPConnection -LocalPort ${porta} -State Listen -ErrorAction Stop | Select-Object -First 1 | ForEach-Object { (Get-Process -Id $_.OwningProcess).ProcessName })`;
      return (
        execFileSync("powershell.exe", ["-NoProfile", "-Command", comando], {
          encoding: "utf8",
          timeout: 3000,
          stdio: ["ignore", "pipe", "ignore"],
        }).trim() || "processo não identificado"
      );
    }
    const resultado = execFileSync("ss", ["-lptn", `sport = :${porta}`], {
      encoding: "utf8",
      timeout: 3000,
      stdio: ["ignore", "pipe", "ignore"],
    });
    return (
      resultado.match(/users:\(\("([^"]+)"/)?.[1] || "processo não identificado"
    );
  } catch {
    return "processo não identificado";
  }
}

// Verifica os caminhos antes de ler ou gravar: links não podem apontar para fora da preparação.
function verificarTemplate(arquivos, raiz) {
  for (const caminho of Object.values(arquivos)) {
    let atual = caminho;
    while (atual !== raiz) {
      if (existsSync(atual) || existeDestino(atual)) {
        exigir(
          !lstatSync(atual).isSymbolicLink(),
          "Template incompatível: os arquivos de configuração não podem usar links simbólicos.",
        );
      }
      atual = dirname(atual);
    }
  }
  exigir(
    !existsSync(arquivos.ambiente),
    "O template já contém backend/.env. Remova credenciais do repositório de templates.",
  );
  exigir(
    JSON.parse(ler(arquivos.backend)).name === "backend" &&
      JSON.parse(ler(arquivos.frontend)).name === "frontend",
    "O template já foi personalizado ou tem nomes de pacotes incompatíveis.",
  );
  try {
    const ignorado = execFileSync(
      "git",
      [
        "-c",
        "core.excludesFile=",
        "check-ignore",
        "--verbose",
        "--no-index",
        "--",
        "backend/.env",
      ],
      { cwd: raiz, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] },
    );
    const origem = ignorado.split(":")[0];
    exigir(
      [".gitignore", "backend/.gitignore"].includes(origem),
      "A regra de exclusão precisa pertencer ao template.",
    );
  } catch {
    throw new Error(
      "O template precisa ignorar backend/.env no .gitignore para proteger as credenciais.",
    );
  }
}

// Pergunta somente por chaves que já existem no exemplo; nunca cria variáveis Keycloak.
async function configurarKeycloak(arquivos) {
  const exemplo = ler(arquivos.exemplo);
  const campos = [
    {
      chaves: [
        "KEYCLOAK_URL",
        "KEYCLOAK_BASE_URL",
        "KEYCLOAK_SERVER_URL",
        "KEYCLOAK_AUTH_SERVER_URL",
      ],
      titulo: "URL do servidor Keycloak",
      validar: validarUrlKeycloak,
    },
    {
      chaves: ["KEYCLOAK_REALM"],
      titulo: "Realm Keycloak",
      validar: validarIdentificadorKeycloak,
    },
    {
      chaves: ["KEYCLOAK_CLIENT_ID"],
      titulo: "Client ID Keycloak",
      validar: validarIdentificadorKeycloak,
    },
  ];
  const valores = {};
  for (const campo of campos) {
    const encontradas = campo.chaves.filter((chave) =>
      new RegExp(`^${chave}=`, "m").test(exemplo),
    );
    exigir(
      encontradas.length <= 1,
      `Configuração Keycloak ambígua no template: ${campo.titulo}.`,
    );
    if (!encontradas.length) continue;
    const chave = encontradas[0];
    const correspondencias = [
      ...exemplo.matchAll(new RegExp(`^${chave}=(.*)$`, "gm")),
    ];
    exigir(
      correspondencias.length === 1,
      `Variável duplicada no template: ${chave}.`,
    );
    const atual = correspondencias[0][1].trim().replace(/^(['"])(.*)\1$/, "$2");
    const sugestao =
      chave === "KEYCLOAK_CLIENT_ID" ? "gesi-framework-stack" : atual;
    valores[chave] = await perguntar(campo.titulo, sugestao, campo.validar);
  }
  return valores;
}

// Monta as alterações em memória. Esta função não grava arquivos.
function montarPlano(dados, arquivos) {
  const plano = new Map();

  // Os nomes dos pacotes e lockfiles precisam continuar iguais para npm ci funcionar.
  for (const [caminho, nomeAnterior, nomeNovo] of [
    [arquivos.backend, "backend", `${dados.nome}-backend`],
    [arquivos.frontend, "frontend", `${dados.nome}-frontend`],
    [arquivos.travaBackend, "backend", `${dados.nome}-backend`],
    [arquivos.travaFrontend, "frontend", `${dados.nome}-frontend`],
  ]) {
    const objeto = JSON.parse(ler(caminho));
    exigir(
      objeto.name === nomeAnterior,
      `O pacote ${caminho} já foi personalizado ou não corresponde ao template.`,
    );
    objeto.name = nomeNovo;
    if (objeto.packages) {
      exigir(
        objeto.packages[""]?.name === nomeAnterior,
        `Lockfile incompatível: ${caminho}`,
      );
      objeto.packages[""].name = nomeNovo;
    }
    if (caminho === arquivos.frontend) {
      exigir(
        objeto.scripts?.dev === "next dev -p 4444",
        "Script dev do frontend alterado; ajuste manualmente a porta.",
      );
      objeto.scripts.dev = `next dev -p ${dados.portaFrontend}`;
    }
    plano.set(caminho, JSON.stringify(objeto, null, 2) + "\n");
  }

  // O Next.js no host acessa a porta publicada; no servidor continua na porta interna 4444.
  plano.set(
    arquivos.configuracaoFrontend,
    substituirUnico(
      ler(arquivos.configuracaoFrontend),
      "http://localhost:3333",
      `http://localhost:${dados.portaBackend}`,
      "configuração do frontend",
    ),
  );
  plano.set(
    arquivos.composeLocal,
    substituirUnico(
      ler(arquivos.composeLocal),
      "name: ${NOME_PROJETO:-gesi-framework-stack}-local",
      `name: \${NOME_PROJETO:-${dados.nome}}-local`,
      "Compose local",
    ),
  );
  plano.set(
    arquivos.composeServidor,
    substituirUnico(
      ler(arquivos.composeServidor),
      "name: ${NOME_PROJETO:-gesi-framework-stack}-server",
      `name: \${NOME_PROJETO:-${dados.nome}}-server`,
      "Compose de servidor",
    ),
  );
  let exemplo = substituirUnico(
    ler(arquivos.exemplo),
    "NOME_PROJETO=gesi-framework-stack",
    `NOME_PROJETO=${dados.nome}`,
    "exemplo de ambiente",
  );
  for (const [antigo, novo] of [
    [
      "# Valid redirect URIs. Exemplo: http://localhost:3333/api/v1/autenticacao/keycloak/retorno",
      `# Valid redirect URIs. Exemplo: http://localhost:${dados.portaBackend}/api/v1/autenticacao/keycloak/retorno`,
    ],
    [
      "# Valid post logout redirect URIs; também é a página após login. Exemplo: http://localhost:4444/",
      `# Valid post logout redirect URIs; também é a página após login. Exemplo: http://localhost:${dados.portaFrontend}/`,
    ],
    [
      "# Web origins são configuradas no painel Keycloak. Exemplo: http://localhost:4444",
      `# Web origins são configuradas no painel Keycloak. Exemplo: http://localhost:${dados.portaFrontend}`,
    ],
  ])
    if (exemplo.includes(antigo))
      exemplo = substituirUnico(exemplo, antigo, novo, "exemplos do Keycloak");
  const configuracaoLocal = {
    APP_URL: `http://localhost:${dados.portaBackend}`,
    CORS_ORIGIN: `http://localhost:${dados.portaFrontend}`,
    DB_PORT: String(dados.portaPostgres),
    POSTGRES_DB: dados.banco,
    POSTGRES_USER: dados.usuario,
    PORTA_BACKEND: String(dados.portaBackend),
    PORTA_FRONTEND: String(dados.portaFrontend),
    PORTA_POSTGRES: String(dados.portaPostgres),
    KEYCLOAK_URL_REALM: dados.urlRealm,
    KEYCLOAK_CLIENT_ID: "gesi-framework-stack",
    KEYCLOAK_URL_RETORNO_LOGIN: `http://localhost:${dados.portaBackend}/api/v1/autenticacao/keycloak/retorno`,
    KEYCLOAK_URL_RETORNO_LOGOUT: `http://localhost:${dados.portaFrontend}/`,
  };
  for (const [chave, valor] of Object.entries(configuracaoLocal))
    exemplo = definirVariavel(
      exemplo,
      chave,
      valor,
      "backend/.env.example",
      chave.startsWith("PORTA_"),
    );
  for (const chave of ["PORTA_BACKEND", "PORTA_FRONTEND"])
    exemplo = exemplo.replace(
      new RegExp(`^# ${chave}=\\d+$`, "gm"),
      () => `# ${chave}=${configuracaoLocal[chave]}`,
    );
  if (dados.dominioCookie)
    exemplo = exemplo.replace(
      /^# SESSION_COOKIE_DOMAIN=$/gm,
      `# SESSION_COOKIE_DOMAIN=${dados.dominioCookie}`,
    );
  plano.set(arquivos.exemplo, exemplo);

  // O único arquivo de ambiente reúne banco, chave, portas publicadas e URLs locais.
  let ambiente = exemplo;
  const valores = {
    APP_KEY: randomBytes(32).toString("base64url"),
    POSTGRES_PASSWORD: dados.senha,
    ...dados.keycloak,
  };
  for (const [chave, valor] of Object.entries(valores))
    ambiente = definirVariavel(ambiente, chave, valor, "backend/.env");
  plano.set(arquivos.ambiente, ambiente);
  return plano;
}

//________________________________________
// 8. INDEPENDÊNCIA DO GIT
//
// Só remove o histórico da cópia temporária, após a personalização terminar.
// Não altera o repositório do CLI nem cria commits ou remotes.
//________________________________________

async function prepararGitIndependente(raiz) {
  const gitOriginal = join(raiz, ".git");
  exigir(
    existsSync(gitOriginal) && lstatSync(gitOriginal).isDirectory(),
    "O clone não possui um .git próprio. Operação interrompida.",
  );
  rmSync(gitOriginal, { recursive: true });
  const criar = await confirmar("Criar um repositório Git independente?");
  if (criar) {
    try {
      execFileSync("git", ["init", "."], { cwd: raiz, stdio: "ignore" });
    } catch {
      throw new Error(
        "Não foi possível criar o Git independente. Confira as permissões e a configuração do Git.",
      );
    }
  }
  return criar;
}

//________________________________________
// 9. FLUXO PRINCIPAL
//
// Executar → clonar → perguntar → configurar → desvincular → entregar.
// Apenas o diretório temporário criado nesta execução pode ser removido em falhas.
//________________________________________

// lstat também detecta links quebrados, que não podem ser sobrescritos.
function existeDestino(caminho) {
  try {
    lstatSync(caminho);
    return true;
  } catch (erro) {
    if (erro.code === "ENOENT") return false;
    throw erro;
  }
}

//________Copia entre volumes somente após reservar o destino desta execução________//
function entregarProjeto(origem, destino) {
  exigir(
    !existeDestino(destino),
    `O diretório ${destino} já existe. Nada será sobrescrito.`,
  );
  try {
    renameSync(origem, destino);
    return;
  } catch (erro) {
    if (erro.code !== "EXDEV") throw erro;
  }

  mkdirSync(destino);
  try {
    for (const nome of readdirSync(origem)) {
      cpSync(join(origem, nome), join(destino, nome), {
        recursive: true,
        force: false,
        errorOnExist: true,
      });
    }
  } catch (erro) {
    rmSync(destino, { recursive: true });
    throw erro;
  }
}

async function iniciar() {
  exigir(
    process.argv.length === 2 ||
      (process.argv[2] === "init" && process.argv.length <= 4),
    "Uso: node gesi.js ou node gesi.js init [nome-do-projeto]",
  );
  abertura();
  exigir(
    process.stdin.isTTY && process.stdout.isTTY,
    "Execute em um terminal interativo: node gesi.js",
  );
  mensagem(
    "●",
    "Enter aceita a sugestão · Setas na confirmação · Ctrl+C cancela",
  );
  const nome = validarNome(
    process.argv[3] ||
      (await perguntar("Nome do projeto", "meu-sistema", validarNome)),
  );
  //________O projeto é criado ao lado deste arquivo, independentemente do terminal________//
  const pai = __dirname;
  const destino = join(pai, nome);
  exigir(
    !existeDestino(destino),
    `O diretório ${nome} já existe. Escolha outro nome; nada será sobrescrito.`,
  );
  await solicitarRepositorio();
  verificarGit();

  let preparacao = mkdtempSync(join(tmpdir(), "gesi-preparacao-"));
  let entregue = false;
  try {
    const raiz = join(preparacao, nome);
    etapa(1, "Baixe o template oficial");
    await clonarTemplate(raiz);
    const arquivos = arquivosDoProjeto(raiz);
    verificarTemplate(arquivos, raiz);

    etapa(2, "Configure e revise seu projeto");
    const dados = await coletarDados(nome, arquivos);
    const plano = montarPlano(dados, arquivos);
    resumo(dados);
    if (!(await confirmar())) throw CANCELADO;
    mensagem("◌", "Personalizando arquivos, ambiente e Docker", "destaque");
    gravarPlano(plano, arquivos);
    mensagem("✓", "Arquivos, ambiente e Docker configurados", "sucesso");

    etapa(3, "Prepare o projeto independente");
    const gitIndependente = await prepararGitIndependente(raiz);
    // Um template antigo pode conter o inicializador; ele não pertence ao projeto final.
    rmSync(join(raiz, "gesi.js"), { force: true });
    exigir(
      !existeDestino(destino),
      `O diretório ${nome} foi criado por outro processo. Nada será sobrescrito.`,
    );
    entregarProjeto(raiz, destino);
    entregue = true;
    rmSync(preparacao, { recursive: true });
    preparacao = null;
    mensagem(
      "✓",
      gitIndependente
        ? "Git independente inicializado, sem commits ou remotes"
        : "Projeto independente, sem repositório Git",
      "sucesso",
    );
    resumo(dados, "Projeto criado");
    mensagem("●", `Projeto disponível em: ${destino}`);
    proximosPassos(destino);
    mensagem("└", "Tudo pronto! Não reinvente a roda, adapte.", "sucesso");
  } finally {
    if (preparacao) {
      try {
        rmSync(preparacao, { recursive: true });
      } catch {
        throw new Error(
          `${entregue ? `Projeto entregue em ${destino}. ` : ""}Não foi possível remover a preparação temporária: ${preparacao}. Remova apenas essa pasta manualmente.`,
        );
      }
    }
  }
}

//________________________________________
// 10. TRATAMENTO DE ERROS
//
// Erros do Git são traduzidos sem imprimir URLs, tokens ou diagnósticos brutos.
//________________________________________

function falhar(erro) {
  if (erro === CANCELADO) {
    mensagem(
      "■",
      "Criação cancelada. Nenhum projeto foi entregue; a preparação temporária foi removida.",
      "aviso",
    );
    process.exitCode = 130;
    return;
  }
  const descricao = `✕ Não foi possível criar o projeto: ${erro.message}`;
  console.error(colorir("erro", linhas(descricao)));
  process.exitCode = 1;
}

if (require.main === module) iniciar().catch(falhar);
