<div align="center">
  <img src="branding/img/logo.svg" alt="TurbNas" width="104" />
  <h1>TurbNas</h1>
  <p><strong>Seu espaço pessoal de arquivos na rede local.</strong></p>
  <p>Transforme um celular Android em um pequeno servidor NAS usando Termux.</p>
</div>

---

## Sobre o projeto

O **TurbNas** é um fork de [gio-yaml/android-nas](https://github.com/gio-yaml/android-nas), criado originalmente por [gio-yaml](https://github.com/gio-yaml). Este repositório mantém a proposta e os créditos do projeto original, mas desenvolve adaptações próprias, incluindo um novo instalador, identidade visual inspirada no Finder do macOS e ferramentas para gerenciar o servidor.

**Desenvolvimento com auxílio de IA:** as adaptações deste fork foram feitas por Darlyson Gabriel com auxílio de inteligência artificial generativa (ChatGPT). A IA foi utilizada como ferramenta de apoio no planejamento, escrita, revisão e documentação das mudanças. O projeto original e sua autoria continuam sendo reconhecidos; o uso de IA não altera a origem do código-base.

A interface de arquivos é fornecida pelo [File Browser](https://github.com/filebrowser/filebrowser). O TurbNas instala o binário, configura o armazenamento compartilhado do Android e aplica um tema por meio do sistema oficial de personalização do File Browser. Este projeto não é um fork do código-fonte do File Browser.

## Recursos

- Instalação guiada no terminal, com etapas e mensagens de estado.
- Interface web inspirada no Finder, com barra superior, painel lateral e cartões de arquivos.
- Visualização em grade por padrão e suporte à visualização em lista.
- Ícone e nome próprios para a instância.
- Detecção de arquitetura e seleção automática do binário.
- Verificação SHA-256 antes da instalação.
- Conta administrativa com senha de no mínimo 12 caracteres.
- Escolha de porta e detecção do endereço IP local.
- Comandos para iniciar, parar, reiniciar, consultar estado e acompanhar logs.
- Acesso ao armazenamento compartilhado em /storage/emulated/0.

## Pré-requisitos

- Dispositivo Android com [Termux](https://f-droid.org/packages/com.termux/) instalado e atualizado.
- Wi-Fi para acessar o servidor a partir de outros dispositivos.
- Espaço livre para baixar o File Browser e armazenar arquivos.

Não é necessário root, depuração USB ou conectar o celular a um computador.

## Instalação

No Termux, execute:

    pkg update
    pkg install git -y
    git clone https://github.com/DarlysonGabriel/TurbNas.git
    cd TurbNas
    bash install.sh

O instalador solicitará acesso ao armazenamento, instalará as dependências, detectará a arquitetura, verificará o download, configurará a conta administrativa e perguntará qual porta utilizar.

A porta padrão é **8080**. A senha precisa ter ao menos **12 caracteres** e não é exibida enquanto é digitada. Ao final, será mostrado um endereço local, por exemplo: http://192.168.1.50:8080.

Abra esse endereço no navegador de outro dispositivo conectado à mesma rede Wi-Fi e entre com as credenciais criadas.

## Gerenciamento

Depois da instalação, use o comando **turbnas**:

| Comando | Ação |
| --- | --- |
| turbnas start | Inicia o servidor em segundo plano. |
| turbnas stop | Encerra o servidor. |
| turbnas restart | Reinicia o servidor. |
| turbnas status | Exibe o estado e o endereço local. |
| turbnas url | Exibe o endereço para acesso. |
| turbnas logs | Acompanha os registros; Ctrl+C encerra a visualização. |
| turbnas help | Mostra a ajuda. |

Banco de dados, tema e logs ficam em ~/.turbnas/.

## Personalização

O tema fica em **branding/custom.css**, e o logotipo em **branding/img/logo.svg**. O instalador copia esses arquivos para ~/.turbnas/branding/ e configura o File Browser para carregá-los.

O estilo busca a organização visual do Finder: barra superior discreta, painel lateral, navegação por caminho, cartões de arquivos e tons claros com realce azul. Há também ajustes para o tema escuro do File Browser.

## Arquiteturas suportadas

| Arquitetura Android/Linux | Pacote |
| --- | --- |
| aarch64 | ARM64 |
| x86_64 | AMD64 |
| i386, i486, i586, i686, x86 | x86 32-bit |
| armv7l | ARMv7 |
| armv6l | ARMv6 |
| armv5*, arm | ARMv5 |

Arquiteturas não reconhecidas são interrompidas sem instalar um pacote incompatível.

## Segurança e limitações

- O TurbNas foi pensado para uso na **rede local**. Não encaminhe a porta no roteador nem exponha a instância diretamente à internet.
- Utilize uma senha forte e mantenha Android e Termux atualizados.
- A conta criada durante a instalação tem privilégios administrativos sobre o armazenamento compartilhado do Android.
- O Android pode encerrar aplicativos em segundo plano devido às configurações de bateria. Em alguns dispositivos, permita atividade em segundo plano para o Termux.
- O servidor precisa continuar em execução no Termux para manter os arquivos acessíveis.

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
