# Preparar ambiente Java, Node.js e Angular no Windows com WSL2 + ASDF

Atualizado em: 2026-04-28  
Ambiente alvo: Windows 10/11 + Ubuntu no WSL2 + Zsh + Oh My Zsh + ASDF

> Objetivo: deixar o notebook pronto para desenvolver com Java, Node.js e Angular usando o WSL2 como ambiente principal.
>
> Regra de ouro: instale Node/Java dentro do WSL2, não no Windows. Assim você evita conflito de PATH, permissões, `node_modules` quebrado e diferença entre terminal da IDE e terminal Linux.

---

## 0. Antes de começar

### O que vamos instalar

- WSL2 com Ubuntu.
- Pacotes base de desenvolvimento no Ubuntu.
- Git.
- Zsh + Oh My Zsh.
- Plugins úteis do Zsh.
- ASDF para controlar versões de Java, Node.js, Maven e Gradle.
- Angular CLI.
- `.zshrc` pronto.
- `.asdfrc` e `.tool-versions`.
- Checklist final para validar se tudo ficou certo.

### Onde salvar seus projetos

Dentro do WSL2, prefira:

```bash
mkdir -p ~/dev
cd ~/dev
```

Evite trabalhar direto em `/mnt/c/...` para projetos Node/Angular/Java. Normalmente fica mais lento e pode dar problema com permissões, links simbólicos e watchers.

---

## 1. Instalar o WSL2 no Windows

Abra o **PowerShell como Administrador** e rode:

```powershell
wsl --install -d Ubuntu
```

Depois reinicie o notebook.

Quando abrir o Ubuntu pela primeira vez, ele vai pedir:

- usuário Linux;
- senha Linux.

Essa senha não aparece enquanto você digita. É normal.

### Conferir se está em WSL2

No PowerShell:

```powershell
wsl -l -v
```

O Ubuntu deve aparecer com `VERSION 2`.

Se aparecer `VERSION 1`, rode:

```powershell
wsl --set-version Ubuntu 2
```

Defina WSL2 como padrão:

```powershell
wsl --set-default-version 2
```

Atualize o WSL:

```powershell
wsl --update
```

---

## 2. Se der erro no WSL

### Erro parecido com `Wsl/CallMsi/Install/REGDB_E_CLASSNOTREG`

Tente nesta ordem:

1. Abra **Configurações > Aplicativos > Aplicativos instalados**.
2. Procure **Windows Subsystem for Linux**.
3. Abra **Opções avançadas**.
4. Clique em **Reparar**.
5. Reinicie o Windows.
6. Abra PowerShell como Administrador e rode:

```powershell
wsl --update
wsl --install -d Ubuntu
```

Se ainda falhar, tente habilitar os recursos manualmente:

```powershell
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
```

Reinicie o Windows e rode:

```powershell
wsl --set-default-version 2
wsl --install -d Ubuntu
```

> Cuidado com `wsl --unregister Ubuntu`: isso apaga a distro e todos os arquivos dentro dela. Só use se for instalação nova e você não tiver nada importante.

---

## 3. Atualizar o Ubuntu e instalar pacotes base

Abra o Ubuntu/WSL e rode:

```bash
sudo apt update
sudo apt upgrade -y
sudo apt install -y \
  git curl wget unzip zip jq make gcc g++ build-essential \
  ca-certificates gnupg dirmngr gpg gawk lsb-release \
  zsh fonts-powerline
```

Confirme:

```bash
git --version
curl --version
zsh --version
```

---

## 4. Configurar Git completo no WSL2

> Faça essa configuração dentro do Ubuntu/WSL, não no Git Bash do Windows. Assim os commits feitos pelo terminal da IDE/WSL saem com a mesma identidade.

### 4.1 Configuração básica

Troque nome e e-mail pelos seus dados:

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu.email@empresa.com"
git config --global init.defaultBranch developer
git config --global core.autocrlf input
git config --global core.eol lf
git config --global pull.rebase false
git config --global fetch.prune true
git config --global rerere.enabled true
git config --global color.ui auto
```

> No projeto E-Vai, normalmente você trabalha a partir da `developer`. Por isso deixei `developer` como branch inicial padrão para repositórios novos. Se no seu time usarem `main`, troque para:
>
> ```bash
> git config --global init.defaultBranch main
> ```

Conferir:

```bash
git config --global --list
```

### 4.2 Editor padrão do Git

Se você usa VS Code:

```bash
git config --global core.editor "code --wait"
```

### 4.3 Evitar problema de quebra de linha entre Windows e Linux

No WSL, use:

```bash
git config --global core.autocrlf input
git config --global core.eol lf
```

Dentro de cada projeto, recomendo ter um `.gitattributes` versionado:

```bash
cat > .gitattributes <<'EOF_GITATTRIBUTES'
* text=auto eol=lf

*.bat text eol=crlf
*.cmd text eol=crlf
*.ps1 text eol=crlf
EOF_GITATTRIBUTES
```

### 4.4 Criar chave SSH

Use o mesmo e-mail do Git:

```bash
ssh-keygen -t ed25519 -C "seu.email@empresa.com"
```

Subir o agente SSH e adicionar a chave:

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519
```

Mostrar a chave pública para copiar:

```bash
cat ~/.ssh/id_ed25519.pub
```

Cadastre essa chave no seu GitHub, GitLab, Bitbucket ou repositório interno da empresa.

### 4.5 Criar configuração SSH para múltiplos Git providers

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh

cat > ~/.ssh/config <<'EOF_SSH'
Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/id_ed25519
  AddKeysToAgent yes

Host gitlab.com
  HostName gitlab.com
  User git
  IdentityFile ~/.ssh/id_ed25519
  AddKeysToAgent yes

Host bitbucket.org
  HostName bitbucket.org
  User git
  IdentityFile ~/.ssh/id_ed25519
  AddKeysToAgent yes
EOF_SSH

chmod 600 ~/.ssh/config
```

Testar conexão:

```bash
ssh -T git@github.com
ssh -T git@gitlab.com
ssh -T git@bitbucket.org
```

É normal aparecer uma mensagem dizendo que você autenticou, mas não tem shell interativo.

### 4.6 Aliases Git úteis

```bash
git config --global alias.st status
git config --global alias.co checkout
git config --global alias.sw switch
git config --global alias.br branch
git config --global alias.cm commit
git config --global alias.lg "log --oneline --decorate --graph --all"
git config --global alias.last "log -1 HEAD --stat"
git config --global alias.unstage "restore --staged"
git config --global alias.discard "restore"
```

### 4.7 Fluxo recomendado para trabalhar sem commitar errado na developer

Antes de começar uma tarefa:

```bash
cd ~/dev/nome-do-projeto
git checkout developer
git pull
git checkout -b feature/TAREFA_123456-descricao-curta
```

Durante o desenvolvimento:

```bash
git status
git add caminho/do/arquivo.ts
git commit -m "[UPT][TAREFA_123456] Descricao curta da alteracao"
git push -u origin feature/TAREFA_123456-descricao-curta
```

Antes de abrir code review:

```bash
npm run build
npm run test
git status
```

Regra prática: code review vem antes da homologação, e não faça merge direto na `developer` antes da homologação.

### 4.8 Se você commitou sem querer na developer

Se ainda não fez push:

```bash
git status
git log --oneline -5
git branch feature/TAREFA_123456-descricao-curta
git reset --hard origin/developer
git checkout feature/TAREFA_123456-descricao-curta
```

Se já fez push na `developer`, não force push sem alinhar com o time. O caminho mais seguro é avisar e combinar o revert:

```bash
git revert HASH_DO_COMMIT
git push
```

### 4.9 Credential helper para HTTPS

Prefira SSH. Mas se precisar usar HTTPS no WSL, configure assim:

```bash
git config --global credential.helper store
```

Na primeira vez que der `git pull` ou `git push`, ele vai pedir usuário e token. Depois fica salvo no WSL.

> Use token de acesso, não senha da conta.

### 4.10 Checklist do Git

```bash
git --version
git config --global user.name
git config --global user.email
git config --global --get init.defaultBranch
ssh-add -l
```

Tudo certo quando:

- `user.name` está com seu nome.
- `user.email` está com seu e-mail correto.
- `init.defaultBranch` está como `developer` ou `main`, conforme o padrão do projeto.
- `ssh-add -l` mostra sua chave.
- `ssh -T git@...` autentica corretamente.

## 5. Instalar Zsh e Oh My Zsh

Backup do `.zshrc`, se existir:

```bash
cp ~/.zshrc ~/.zshrc.backup.$(date +%Y%m%d%H%M%S) 2>/dev/null || true
```

Definir Zsh como shell padrão:

```bash
chsh -s "$(which zsh)"
```

Instalar Oh My Zsh:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
```

Feche e abra o terminal do Ubuntu depois disso.

### Plugins úteis do Zsh

```bash
git clone https://github.com/zsh-users/zsh-autosuggestions \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions"

git clone https://github.com/zsh-users/zsh-syntax-highlighting \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting"
```

---

## 6. Instalar ASDF

O ASDF atual usa binário e shims no PATH. Não siga tutorial velho que depende apenas de `asdf.sh`, porque isso era comum nas versões antigas.

### Instalação por binário oficial

Rode no Ubuntu/WSL:

```bash
mkdir -p ~/.local/bin
ASDF_VERSION="v0.19.0"

case "$(dpkg --print-architecture)" in
  amd64)
    ASDF_ARCH="amd64"
    ;;
  arm64)
    ASDF_ARCH="arm64"
    ;;
  *)
    echo "Arquitetura não suportada automaticamente. Baixe manualmente em https://github.com/asdf-vm/asdf/releases"
    exit 1
    ;;
esac

curl -fsSL \
  "https://github.com/asdf-vm/asdf/releases/download/${ASDF_VERSION}/asdf-${ASDF_VERSION}-linux-${ASDF_ARCH}.tar.gz" \
  -o /tmp/asdf.tar.gz

tar -xzf /tmp/asdf.tar.gz -C ~/.local/bin asdf
chmod +x ~/.local/bin/asdf
```

> Se o link do `.tar.gz` mudar, baixe manualmente o arquivo Linux correspondente à sua arquitetura em:  
> `https://github.com/asdf-vm/asdf/releases`

Agora adicione o ASDF no `.zshrc`. O arquivo completo está na seção 8, mas o mínimo é:

```bash
export ASDF_DATA_DIR="$HOME/.asdf"
export PATH="$HOME/.local/bin:${ASDF_DATA_DIR}/shims:$PATH"
```

Recarregue:

```bash
source ~/.zshrc
```

Valide:

```bash
type -a asdf
asdf --version
```

### Completar comandos do ASDF no Zsh

Depois que `asdf` funcionar:

```bash
mkdir -p "${ASDF_DATA_DIR:-$HOME/.asdf}/completions"
asdf completion zsh > "${ASDF_DATA_DIR:-$HOME/.asdf}/completions/_asdf"
```

---

## 7. Criar `.asdfrc`

Crie o arquivo:

```bash
cat > ~/.asdfrc <<'EOF'
legacy_version_file = yes
always_keep_download = no
plugin_repository_last_check_duration = 60
EOF
```

Isso ajuda o ASDF a reconhecer arquivos como `.nvmrc` e `.node-version`, quando o plugin suporta.

---

## 8. `.zshrc` pronto

Substitua seu `~/.zshrc` por este conteúdo:

```bash
cat > ~/.zshrc <<'EOF'
# ==============================
# ZSH / Oh My Zsh
# ==============================

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"

# ASDF precisa vir antes para shims ficarem disponíveis.
export ASDF_DATA_DIR="$HOME/.asdf"
export PATH="$HOME/.local/bin:${ASDF_DATA_DIR}/shims:$PATH"

# Completion do ASDF.
fpath=("${ASDF_DATA_DIR}/completions" $fpath)

plugins=(
  git
  npm
  node
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

# ==============================
# Variáveis padrão
# ==============================

export EDITOR="code --wait"
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"

# JAVA_HOME pelo plugin do ASDF Java.
if [ -f "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh" ]; then
  . "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh"
fi

# ==============================
# Aliases úteis
# ==============================

alias ll="ls -lah"
alias cls="clear"

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gco="git checkout"
alias gp="git pull"
alias gps="git push"
alias gl="git log --oneline --decorate --graph --all"

alias ni="npm install"
alias nr="npm run"
alias ns="npm start"
alias nt="npm test"
alias nb="npm run build"
alias nl="npm run lint"

alias ngs="ng serve"
alias ngb="ng build"
alias ngt="ng test"

alias limpar-node="rm -rf node_modules package-lock.json && npm install"

# ==============================
# Funções úteis
# ==============================

criarProjeto() {
  mkdir -p "$HOME/dev/$1" && cd "$HOME/dev/$1"
}

verAmbiente() {
  echo "Shell: $SHELL"
  echo "ASDF: $(asdf --version 2>/dev/null || echo 'não encontrado')"
  echo "Java: $(java -version 2>&1 | head -n 1 || echo 'não encontrado')"
  echo "Node: $(node --version 2>/dev/null || echo 'não encontrado')"
  echo "NPM: $(npm --version 2>/dev/null || echo 'não encontrado')"
  echo "Angular CLI: $(ng version --version 2>/dev/null || echo 'não encontrado')"
}
EOF
```

Recarregue:

```bash
source ~/.zshrc
```

---

## 9. Instalar Node.js com ASDF

Dependências do plugin Node.js:

```bash
sudo apt install -y dirmngr gpg curl gawk
```

Adicionar plugin:

```bash
asdf plugin add nodejs https://github.com/asdf-vm/asdf-nodejs.git
```

Criar pacotes globais padrão para todo Node novo instalado pelo ASDF:

```bash
cat > ~/.default-npm-packages <<'EOF'
@angular/cli
npm-check-updates
EOF
```

Instalar uma versão LTS atual de Node.

Opção prática:

```bash
NODE_VERSION="$(asdf latest nodejs 22)"
asdf install nodejs "$NODE_VERSION"
asdf set -u nodejs "$NODE_VERSION"
asdf reshim nodejs
```

Valide:

```bash
node --version
npm --version
ng version
```

> Se o projeto da empresa usar outra versão de Node, entre na pasta do projeto e rode:
>
> ```bash
> asdf install nodejs 18.20.8
> asdf set nodejs 18.20.8
> asdf reshim nodejs
> ```
>
> Isso cria um `.tool-versions` local só para aquele projeto.

---

## 10. Instalar Java com ASDF

Dependências do plugin Java:

```bash
sudo apt install -y curl unzip jq
```

Adicionar plugin:

```bash
asdf plugin add java https://github.com/halcyon/asdf-java.git
```

Listar opções de Java 21:

```bash
asdf list all java temurin-21
```

Instalar a última Temurin 21 disponível automaticamente:

```bash
JAVA_VERSION="$(asdf list all java temurin-21 | grep '^temurin-21' | tail -n 1)"
echo "Instalando Java: $JAVA_VERSION"
asdf install java "$JAVA_VERSION"
asdf set -u java "$JAVA_VERSION"
asdf reshim java
```

Recarregar shell para aplicar `JAVA_HOME`:

```bash
source ~/.zshrc
```

Validar:

```bash
java -version
echo "$JAVA_HOME"
```

### Se precisar de Java 17

```bash
JAVA17_VERSION="$(asdf list all java temurin-17 | grep '^temurin-17' | tail -n 1)"
echo "Instalando Java 17: $JAVA17_VERSION"
asdf install java "$JAVA17_VERSION"
```

Na pasta de um projeto específico:

```bash
cd ~/dev/seu-projeto-java
asdf set java "$JAVA17_VERSION"
java -version
```

---

## 11. Maven e Gradle com ASDF

### Maven

```bash
asdf plugin add maven https://github.com/halcyon/asdf-maven
MAVEN_VERSION="$(asdf latest maven)"
asdf install maven "$MAVEN_VERSION"
asdf set -u maven "$MAVEN_VERSION"
asdf reshim maven
mvn --version
```

### Gradle

Use apenas se seu projeto realmente precisa rodar Gradle fora do wrapper `./gradlew`.

```bash
asdf plugin add gradle https://github.com/rfrancis/asdf-gradle.git
GRADLE_VERSION="$(asdf latest gradle)"
asdf install gradle "$GRADLE_VERSION"
asdf set -u gradle "$GRADLE_VERSION"
asdf reshim gradle
gradle --version
```

> Em projetos com `mvnw` ou `gradlew`, prefira usar o wrapper do próprio projeto:
>
> ```bash
> ./mvnw test
> ./gradlew test
> ```

---

## 12. Angular CLI

Se você criou `~/.default-npm-packages` antes de instalar Node, o Angular CLI já deve estar instalado.

Valide:

```bash
ng version
```

Se não estiver:

```bash
npm install -g @angular/cli
asdf reshim nodejs
ng version
```

Criar projeto de teste:

```bash
cd ~/dev
ng new teste-angular
cd teste-angular
ng serve --host 0.0.0.0
```

Acesse no Windows:

```text
http://localhost:4200
```

---

## 13. Configurar IDE

### VS Code

No Windows, instale a extensão **WSL**.

No Ubuntu/WSL:

```bash
cd ~/dev
code .
```

### IntelliJ / WebStorm

Sugestão prática:

1. Mantenha a IDE no Windows.
2. Abra o projeto pelo caminho WSL:
   - `\\wsl$\Ubuntu\home\SEU_USUARIO\dev\seu-projeto`
3. Configure o terminal da IDE para usar WSL:
   - Shell path: `wsl.exe`
4. Para Node.js, selecione o interpretador dentro do WSL quando a IDE pedir.
5. Para Java SDK, aponte para o JDK instalado pelo ASDF dentro do WSL se a IDE oferecer suporte ao WSL.

---

## 14. Criar `.tool-versions` para um projeto

Dentro da pasta do projeto:

```bash
cd ~/dev/seu-projeto
asdf current
```

Exemplo com Node e Java:

```bash
asdf set nodejs "$(node --version | sed 's/v//')"
asdf set java "$(asdf current java | awk '{print $2}')"
```

O arquivo ficará parecido com:

```text
nodejs 22.x.x
java temurin-21.x.x+xx.x.LTS
```

Commitar esse arquivo ajuda todo mundo do time a usar as mesmas versões.

---

## 15. Checklist final

Rode:

```bash
verAmbiente
```

E também:

```bash
wsl.exe -l -v
git --version
zsh --version
asdf --version
asdf plugin list
java -version
echo "$JAVA_HOME"
node --version
npm --version
ng version
mvn --version
```

Tudo certo quando:

- Ubuntu aparece como WSL2.
- `asdf --version` funciona.
- `java -version` funciona.
- `JAVA_HOME` não está vazio.
- `node --version` funciona.
- `npm --version` funciona.
- `ng version` funciona.
- `mvn --version` funciona, se você instalou Maven.

---

## 16. Problemas comuns

### `asdf: command not found`

Rode:

```bash
echo "$PATH"
ls -lah ~/.local/bin/asdf
source ~/.zshrc
type -a asdf
```

Seu `.zshrc` precisa ter:

```bash
export PATH="$HOME/.local/bin:${ASDF_DATA_DIR}/shims:$PATH"
```

### `node: command not found` depois de instalar

```bash
asdf current
asdf reshim nodejs
source ~/.zshrc
```

### `ng: command not found`

```bash
npm list -g --depth=0
npm install -g @angular/cli
asdf reshim nodejs
ng version
```

### `JAVA_HOME` vazio

```bash
ls "${ASDF_DATA_DIR:-$HOME/.asdf}/plugins/java/set-java-home.zsh"
source ~/.zshrc
echo "$JAVA_HOME"
```

Confirme que existe este bloco no `.zshrc`:

```bash
if [ -f "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh" ]; then
  . "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh"
fi
```

### Permissão ruim com `node_modules`

Evite `sudo npm install`.

Use:

```bash
rm -rf node_modules package-lock.json
npm install
```

Se o projeto estiver em `/mnt/c`, mova para `~/dev`.

### Watcher do Angular falhando no WSL

Rode:

```bash
echo fs.inotify.max_user_watches=524288 | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

---

## 17. Script rápido para colar no WSL

Use depois que o Ubuntu já estiver instalado.

```bash
sudo apt update
sudo apt upgrade -y
sudo apt install -y \
  git curl wget unzip zip jq make gcc g++ build-essential \
  ca-certificates gnupg dirmngr gpg gawk lsb-release \
  zsh fonts-powerline

mkdir -p ~/dev ~/.local/bin

chsh -s "$(which zsh)"

if [ ! -d "$HOME/.oh-my-zsh" ]; then
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

git clone https://github.com/zsh-users/zsh-autosuggestions \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions" 2>/dev/null || true

git clone https://github.com/zsh-users/zsh-syntax-highlighting \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting" 2>/dev/null || true

ASDF_VERSION="v0.19.0"

case "$(dpkg --print-architecture)" in
  amd64)
    ASDF_ARCH="amd64"
    ;;
  arm64)
    ASDF_ARCH="arm64"
    ;;
  *)
    echo "Arquitetura não suportada automaticamente."
    exit 1
    ;;
esac

curl -fsSL \
  "https://github.com/asdf-vm/asdf/releases/download/${ASDF_VERSION}/asdf-${ASDF_VERSION}-linux-${ASDF_ARCH}.tar.gz" \
  -o /tmp/asdf.tar.gz

tar -xzf /tmp/asdf.tar.gz -C ~/.local/bin asdf
chmod +x ~/.local/bin/asdf

cat > ~/.asdfrc <<'EOF'
legacy_version_file = yes
always_keep_download = no
plugin_repository_last_check_duration = 60
EOF

cat > ~/.default-npm-packages <<'EOF'
@angular/cli
npm-check-updates
EOF

cat > ~/.zshrc <<'EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"

export ASDF_DATA_DIR="$HOME/.asdf"
export PATH="$HOME/.local/bin:${ASDF_DATA_DIR}/shims:$PATH"
fpath=("${ASDF_DATA_DIR}/completions" $fpath)

plugins=(
  git
  npm
  node
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

export EDITOR="code --wait"
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"

if [ -f "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh" ]; then
  . "${ASDF_DATA_DIR}/plugins/java/set-java-home.zsh"
fi

alias ll="ls -lah"
alias cls="clear"

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gco="git checkout"
alias gp="git pull"
alias gps="git push"
alias gl="git log --oneline --decorate --graph --all"

alias ni="npm install"
alias nr="npm run"
alias ns="npm start"
alias nt="npm test"
alias nb="npm run build"
alias nl="npm run lint"

alias ngs="ng serve"
alias ngb="ng build"
alias ngt="ng test"

alias limpar-node="rm -rf node_modules package-lock.json && npm install"

criarProjeto() {
  mkdir -p "$HOME/dev/$1" && cd "$HOME/dev/$1"
}

verAmbiente() {
  echo "Shell: $SHELL"
  echo "ASDF: $(asdf --version 2>/dev/null || echo 'não encontrado')"
  echo "Java: $(java -version 2>&1 | head -n 1 || echo 'não encontrado')"
  echo "Node: $(node --version 2>/dev/null || echo 'não encontrado')"
  echo "NPM: $(npm --version 2>/dev/null || echo 'não encontrado')"
  echo "Angular CLI: $(ng version --version 2>/dev/null || echo 'não encontrado')"
}
EOF

export ASDF_DATA_DIR="$HOME/.asdf"
export PATH="$HOME/.local/bin:${ASDF_DATA_DIR}/shims:$PATH"

mkdir -p "${ASDF_DATA_DIR}/completions"
asdf completion zsh > "${ASDF_DATA_DIR}/completions/_asdf"

asdf plugin add nodejs https://github.com/asdf-vm/asdf-nodejs.git || true
NODE_VERSION="$(asdf latest nodejs 22)"
asdf install nodejs "$NODE_VERSION"
asdf set -u nodejs "$NODE_VERSION"
asdf reshim nodejs

asdf plugin add java https://github.com/halcyon/asdf-java.git || true
JAVA_VERSION="$(asdf list all java temurin-21 | grep '^temurin-21' | tail -n 1)"
asdf install java "$JAVA_VERSION"
asdf set -u java "$JAVA_VERSION"
asdf reshim java

asdf plugin add maven https://github.com/halcyon/asdf-maven || true
MAVEN_VERSION="$(asdf latest maven)"
asdf install maven "$MAVEN_VERSION"
asdf set -u maven "$MAVEN_VERSION"
asdf reshim maven

echo "Finalizado. Feche e abra o terminal Ubuntu/WSL, depois rode: verAmbiente"
```

---

## 18. Fontes oficiais consultadas

- Microsoft WSL: `https://learn.microsoft.com/windows/wsl/install`
- Microsoft WSL Troubleshooting: `https://learn.microsoft.com/windows/wsl/troubleshooting`
- ASDF Getting Started: `https://asdf-vm.com/guide/getting-started.html`
- ASDF Plugins: `https://asdf-vm.com/manage/plugins.html`
- ASDF Node.js plugin: `https://github.com/asdf-vm/asdf-nodejs`
- ASDF Java plugin: `https://github.com/halcyon/asdf-java`
- Angular installation: `https://angular.dev/installation`
- Angular CLI local setup: `https://angular.dev/tools/cli/setup-local`

---

## 19. Ordem recomendada no dia a dia

Quando clonar um projeto:

```bash
cd ~/dev
git clone URL_DO_PROJETO
cd NOME_DO_PROJETO
asdf install
npm install
npm run build
npm test
```

Para Java:

```bash
cd ~/dev/NOME_DO_PROJETO
asdf install
./mvnw test
# ou
mvn test
```

Para Angular:

```bash
cd ~/dev/NOME_DO_PROJETO
asdf install
npm install
npm run lint
npm run test
npm run build
ng serve
```
