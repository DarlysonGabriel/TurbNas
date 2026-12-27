<div align="center">
  <img src="branding/img/logo.svg" alt="TurbNas" width="104" />
  <h1>TurbNas</h1>
  <p><strong>Seu espaço pessoal de arquivos na rede local.</strong></p>
  <p>Transforme um celular Android em um pequeno servidor NAS usando Termux.</p>
</div>

---

## Sobre o projeto

O **TurbNas** é um fork de [gio-yaml/android-nas](https://github.com/gio-yaml/android-nas), criado originalmente por [gio-yaml](https://github.com/gio-yaml). Ele mantém a ideia central do projeto original — transformar um celular Android em um servidor de arquivos acessível pela rede — e desenvolve uma experiência própria de instalação, interface e gerenciamento.

A interface e o mecanismo de gerenciamento de arquivos são fornecidos pelo [File Browser](https://github.com/filebrowser/filebrowser). O TurbNas compila e configura essa ferramenta para o ambiente Android/Termux e aplica uma identidade visual própria usando o sistema de personalização do File Browser. Este projeto não é um fork do código-fonte do File Browser.

**Desenvolvimento com auxílio de IA:** as adaptações deste fork foram feitas por Darlyson Gabriel com auxílio de inteligência artificial generativa (ChatGPT). A IA foi utilizada como ferramenta de apoio no planejamento, escrita, revisão e documentação das mudanças. O projeto original e sua autoria continuam sendo reconhecidos; o uso de IA não altera a origem do código-base.

## Por que este fork foi criado?

A motivação principal foi a interface do projeto original. Ela cumpria sua função, mas pareceu simples demais para a experiência que eu gostaria de construir. A ideia foi aproveitar a base funcional criada por gio-yaml e experimentar uma versão mais moderna, personalizada e com mais recursos de gerenciamento.

Em vez de apenas instalar e executar o servidor, o TurbNas busca oferecer uma experiência mais completa: uma interface web inspirada no Finder do macOS, uma identidade visual própria, um instalador mais organizado e comandos personalizados para controlar o servidor sem precisar encerrar o processo manualmente no terminal.

O objetivo não é desmerecer ou substituir o projeto original. O fork existe para explorar melhorias e funcionalidades que vão além da proposta mais minimalista da implementação de origem, mantendo os créditos e reconhecendo o trabalho que tornou esta adaptação possível.

## Comparação com o projeto original

| Área | gio-yaml/android-nas (original) | TurbNas (este fork) |
| --- | --- | --- |
| **Objetivo** | Transformar um Android com Termux em um servidor de arquivos pela rede. | Mantém o mesmo objetivo e amplia a experiência de uso e gerenciamento. |
| **Instalação** | Script direto, com etapas simples e mensagens no terminal. | Instalador com identidade visual no terminal, etapas numeradas, validações e mensagens de erro. |
| **Mecanismo de arquivos** | Instala o File Browser usando um binário Linux pré-compilado. | Compila o frontend com Node.js/pnpm e o backend com Go para Android, incorporando os arquivos web ao executável. |
| **Interface web** | Interface padrão do File Browser. | Tema próprio inspirado no Finder do macOS, com logotipo, cores e visualização em grade como padrão. |
| **Idioma e apresentação** | Configuração mais próxima dos padrões do File Browser. | Configura português, nome TurbNas, cor de destaque e identidade visual própria. |
| **Controle do servidor** | O instalador inicia o servidor em primeiro plano; `Ctrl+C` encerra o processo. | Comando `turbnas` para iniciar, parar, reiniciar, consultar estado, exibir endereço e acompanhar logs. |
| **Execução** | O processo fica vinculado à sessão do terminal que executou o instalador. | O servidor pode ser iniciado em segundo plano e controlado separadamente pelo terminal. |
| **Organização dos dados** | Banco de dados em `~/.filebrowser/`. | Banco, PID, porta, logs e arquivos de personalização organizados em `~/.turbnas/`. |

O núcleo da solução continua sendo o File Browser. A diferença é a camada construída ao redor dele: instalação adaptada ao Android, personalização visual e ferramentas próprias para administrar o serviço.

## Recursos

- Instalação guiada no terminal, com etapas, validações e mensagens de estado.
- Compilação do File Browser para Android, evitando incompatibilidade entre binários Linux e o ambiente do Termux.
- Interface web inspirada no Finder, com barra superior, painel lateral e cartões de arquivos.
- Visualização em grade por padrão e suporte à visualização em lista.
- Identidade visual própria, com nome, logotipo e cor de destaque.
- Configuração automática de português e do armazenamento compartilhado do Android.
- Criação ou atualização de uma conta administrativa com senha de no mínimo 12 caracteres.
- Escolha de porta, verificação de disponibilidade e detecção do endereço IP local.
- Gerenciamento do servidor em segundo plano por meio do comando `turbnas`.
- Registros de execução disponíveis por comando.

## Pré-requisitos

- Dispositivo Android com [Termux](https://f-droid.org/packages/com.termux/) instalado e atualizado.
- Wi-Fi para acessar o servidor a partir de outros dispositivos.
- Espaço livre para instalar Go, Node.js, npm e pnpm, baixar as dependências e compilar o File Browser.

O instalador instala automaticamente as dependências necessárias, incluindo Go, Node.js (24 ou superior), npm, pnpm, Python, Wget, Tar e Coreutils. A compilação inicial baixa o código-fonte e as dependências do frontend, gera os arquivos da interface e os incorpora ao executável Android. Esse processo pode levar vários minutos e utilizar mais memória e armazenamento do que uma instalação baseada em um binário já pronto. Os arquivos temporários de compilação são removidos ao final.

Não é necessário root, depuração USB ou conectar o celular a um computador.

## Instalação

No Termux, execute:

    pkg update
    pkg install git -y
    git clone https://github.com/DarlysonGabriel/TurbNas.git
    cd TurbNas
    bash install.sh

O instalador solicitará acesso ao armazenamento, instalará as dependências, verificará a arquitetura Android, compilará a interface web e o backend do File Browser, configurará a conta administrativa e perguntará qual porta utilizar. Ao final, fará uma requisição HTTP local para confirmar que a página inicial está sendo servida corretamente.

A porta padrão é **8080**. A senha precisa ter ao menos **12 caracteres** e não é exibida enquanto é digitada. Ao final, será mostrado um endereço local, por exemplo: http://192.168.1.50:8080.

Abra esse endereço no navegador de outro dispositivo conectado à mesma rede Wi-Fi e entre com as credenciais criadas.

## Gerenciamento do servidor

Depois da instalação, use o comando **`turbnas`** em qualquer diretório do Termux. Ele controla o serviço sem precisar executar novamente o instalador.

| Comando | Ação |
| --- | --- |
| `turbnas start` | Inicia o servidor em segundo plano. |
| `turbnas stop` | Encerra o servidor. |
| `turbnas restart` | Encerra e inicia novamente o servidor. |
| `turbnas status` | Exibe se o servidor está em execução e, quando ativo, mostra o endereço local. |
| `turbnas url` | Exibe o endereço para acessar o servidor. |
| `turbnas logs` | Acompanha os registros do servidor em tempo real. Pressione `Ctrl+C` para sair da visualização. |
| `turbnas help` | Mostra a lista de comandos e a ajuda. |

Executar apenas `turbnas`, sem argumento, equivale a `turbnas status`.

Exemplos:

    turbnas status
    turbnas stop
    turbnas start
    turbnas logs

O banco de dados, o arquivo de PID, a porta configurada, os logs e os arquivos de personalização ficam em **`~/.turbnas/`**. Encerrar a visualização dos logs com `Ctrl+C` não encerra o servidor; para pará-lo, use `turbnas stop`.

## Compilação e verificação

O instalador não utiliza o executável Go isoladamente. Ele baixa o código-fonte da versão fixada do File Browser, fixa o Vite em **8.3.7** e executa `pnpm install --no-frozen-lockfile` e `pnpm run build` dentro de `frontend/`, verifica a existência de `frontend/dist/index.html` e só então executa `go build` na raiz do projeto. A atualização do Vite é necessária porque o Rolldown 1.0.x do lockfile original pode causar `SIGILL` em determinados processadores Android ARM64; o Vite 8.3.7 resolve Rolldown 1.2.19, cuja correção para Android ARM64 foi validada em um dispositivo Termux real. O pacote `frontend` utiliza `go:embed` para incorporar os arquivos gerados ao binário.

Depois de iniciar o servidor, o instalador consulta `http://127.0.0.1:<porta>/` e exige uma resposta HTTP 200 contendo HTML. Se a interface não responder, o instalador interrompe o serviço e mostra os registros recentes em vez de declarar a instalação concluída.

O repositório também executa uma compilação automatizada e um teste HTTP da página inicial a cada atualização da branch `main`.

## Dashboard e gerenciamento

A versão 0.4.0 adiciona uma Dashboard administrativa ao File Browser, com atualização periódica do estado do servidor, armazenamento disponível, memória RAM, atividade de leitura e gravação do disco (quando o Android disponibilizar esses contadores), endereços IP, porta e tempo de atividade.

A Dashboard também reúne dispositivos autenticados vistos recentemente, transferências HTTP/TUS em execução e histórico desta execução, a fila de uploads do navegador e configurações de porta e diretório raiz. As alterações de porta ou diretório raiz são persistidas e exigem reiniciar o serviço com `turbnas restart`.

Os temas disponíveis são Claro, Escuro, Anos 80 (synthwave) e Anos 90 (inspirado no Windows 95/98). A escolha fica salva no navegador em que foi feita.

A lista de dispositivos representa clientes autenticados que fizeram requisições recentemente; não é uma lista de conexões TCP permanentes. A fila cancelável mostra os uploads iniciados no navegador atual. Transferências observadas pelo servidor são acompanhadas enquanto a requisição está ativa e entram no histórico da execução atual.

Os recursos próprios do TurbNas são aplicados à fonte fixada do File Browser pelo script `patches/apply.py`, durante a instalação e na compilação automatizada. Isso mantém o código upstream fora do repositório e torna o processo de atualização reproduzível.

## Licenciamento

Os arquivos originais do TurbNas e suas adições próprias estão sob a licença MIT deste repositório. O File Browser v2.63.23 é um componente de terceiros sob Apache License 2.0. Consulte `THIRD_PARTY_NOTICES.md`; as licenças e os avisos dos componentes de terceiros permanecem válidos.

## Personalização

O tema fica em **`branding/custom.css`**, e o logotipo em **`branding/img/logo.svg`**. O instalador copia esses arquivos para **`~/.turbnas/branding/`** e configura o File Browser para carregá-los.

O estilo busca a organização visual do Finder: barra superior discreta, painel lateral, navegação por caminho, cartões de arquivos e tons claros com realce azul. Há também ajustes para o tema escuro do File Browser.

## Arquiteturas suportadas

O instalador verifica o ambiente com o compilador Go e compila o File Browser para o sistema Android. Atualmente, as arquiteturas habilitadas são:

| Arquitetura | Valores detectados pelo Go |
| --- | --- |
| Android ARM64 | `GOOS=android`, `GOARCH=arm64` |
| Android ARM 32-bit | `GOOS=android`, `GOARCH=arm` |

Dispositivos x86 e x86_64 não estão habilitados no instalador atual.

## Segurança e limitações

- O TurbNas foi pensado para uso na **rede local**. Não encaminhe a porta no roteador nem exponha a instância diretamente à internet.
- Utilize uma senha forte e mantenha Android e Termux atualizados.
- A conta criada durante a instalação tem privilégios administrativos sobre o armazenamento compartilhado do Android.
- O Android pode encerrar aplicativos em segundo plano devido às configurações de bateria. Em alguns dispositivos, permita atividade em segundo plano para o Termux.
- O servidor precisa continuar em execução no Termux para manter os arquivos acessíveis.
- O servidor é iniciado escutando em todas as interfaces de rede do dispositivo (`0.0.0.0`). Proteja o acesso com uma senha forte e utilize-o apenas em redes confiáveis.

### Dependência File Browser arquivada

O File Browser é um projeto de terceiros. O TurbNas utiliza a versão **v2.63.23**, última versão publicada antes do arquivamento do repositório em **1º de setembro de 2026**. O projeto original não recebe mais atualizações, correções ou suporte de segurança. Vulnerabilidades futuras ou ainda não corrigidas nessa dependência não serão resolvidas por atualizações upstream.

Trate o TurbNas como uma solução pessoal para rede local, não como um serviço público ou exposto à internet.

## Créditos, fork e desenvolvimento

- **Autor do projeto original:** [gio-yaml](https://github.com/gio-yaml).
- **Repositório original (base deste fork):** [gio-yaml/android-nas](https://github.com/gio-yaml/android-nas).
- **Responsável por este fork e suas adaptações:** Darlyson Gabriel.
- **Assistência de desenvolvimento:** inteligência artificial generativa (ChatGPT), utilizada como apoio para planejamento, implementação, revisão e documentação das adaptações.
- **Gerenciador web de arquivos:** [filebrowser/filebrowser](https://github.com/filebrowser/filebrowser).

O TurbNas não reivindica a autoria do projeto original. As alterações específicas deste repositório são uma adaptação independente construída sobre o trabalho de gio-yaml, com assistência de IA.

### Referências do projeto

- **Projeto base:** [gio-yaml/android-nas](https://github.com/gio-yaml/android-nas), por [gio-yaml](https://github.com/gio-yaml).
- **Gerenciador web de arquivos:** [filebrowser/filebrowser](https://github.com/filebrowser/filebrowser).
- **Fork e adaptações:** [DarlysonGabriel/TurbNas](https://github.com/DarlysonGabriel/TurbNas).

O TurbNas mantém o reconhecimento ao projeto original e identifica explicitamente as adaptações deste fork.
