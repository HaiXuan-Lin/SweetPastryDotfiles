export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH

# ---------------------------------------------------------------------------
# Startup-speed helper: cache the output of slow "print init code" commands.
#   _cached_eval <name> <binary> <command...>
# The cache is rebuilt when the binary is upgraded, or after:
#   rm -rf ~/.cache/zsh
# ---------------------------------------------------------------------------
_cached_eval() {
    local name=$1 bin=$2 dir="$HOME/.cache/zsh" stamp tmp
    shift 2
    [[ -x $bin ]] || return 0
    local file="$dir/$name.zsh"
    [[ -r $file ]] && IFS= read -r stamp < "$file"
    if [[ $stamp != "# ${bin:A}" || ${bin:A} -nt $file ]]; then
        mkdir -p "$dir"
        tmp="$file.$$"
        if { print -r -- "# ${bin:A}"; "$@" 2>/dev/null } > "$tmp"; then
            mv -f "$tmp" "$file"
        else
            rm -f "$tmp"
            eval "$("$@" 2>/dev/null)"
            return
        fi
    fi
    source "$file"
}

# Docker CLI completions (must be on fpath before Oh My Zsh runs compinit)
fpath=(/Users/Lin/.docker/completions $fpath)

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="simple"
plugins=(git) # Lin disabled this line, deleted 'git'
source $ZSH/oh-my-zsh.sh

# Tab completion (ls, cd, ...) offers hidden files and folders too.
# Only affects completion: globs such as `rm *` still skip dotfiles.
_comp_options+=(globdots)
# Offer ./ and ../ only once a dot has been typed, so they don't clutter the list
zstyle -d ':completion:*' special-dirs
zstyle -e ':completion:*' special-dirs '[[ $PREFIX = (*/|)(.|..) ]] && reply=(true)'

# Cling
export SDKROOT="$(xcrun --show-sdk-path)"
export PATH="/Users/Lin/Documents/GitHub/cling-build/bin:$PATH"

# Mathematica/Wolfram Engine
export WOLFRAMSCRIPT_KERNELPATH="/Applications/Wolfram/Wolfram Engine.app/Contents/MacOS/WolframKernel"
export PATH="/Applications/Wolfram/Wolfram Engine.app/Contents/Resources/Wolfram Player.app/Contents/MacOS:$PATH"

# MATLAB
export PATH="/Applications/MATLAB_R2026a.app/bin:$PATH"

# Alacrity
export PATH="$PATH:/Applications/Alacritty.app/Contents/MacOS"

. "$HOME/.local/bin/env"

# mamba (cached "mamba shell hook"; replaces the block from `mamba shell init`)
export MAMBA_EXE='/opt/anaconda3/bin/mamba'
export MAMBA_ROOT_PREFIX='/opt/anaconda3'
_cached_eval mamba "$MAMBA_EXE" "$MAMBA_EXE" shell hook --shell zsh --root-prefix "$MAMBA_ROOT_PREFIX"

# conda (replaces the block from `conda init`, which starts Python twice)
if [[ -f /opt/anaconda3/etc/profile.d/conda.sh ]]; then
    . /opt/anaconda3/etc/profile.d/conda.sh
    if [[ $CONDA_SHLVL == 0 ]]; then
        # Same result as `conda activate base` in a fresh shell
        path=(/opt/anaconda3/bin ${path:#/opt/anaconda3/bin})
        export CONDA_PREFIX=/opt/anaconda3 CONDA_SHLVL=1 CONDA_DEFAULT_ENV=base
        export CONDA_PROMPT_MODIFIER='(base) '
        PS1="$CONDA_PROMPT_MODIFIER$PS1"
        for _f in /opt/anaconda3/etc/conda/activate.d/*.sh(N); do . "$_f"; done
        unset _f
    else
        # Nested shell with an environment already active: let conda sort it out
        conda activate base
    fi
else
    export PATH="/opt/anaconda3/bin:$PATH"
fi

# cargo
export PATH="$HOME/.cargo/bin:$PATH"

# SDKMAN: candidates go on PATH now, the `sdk` command itself loads on first use
# (sdkman_auto_env needs the eager version: source sdkman-init.sh here instead)
export SDKMAN_DIR="$HOME/.sdkman"
if [[ -s $SDKMAN_DIR/bin/sdkman-init.sh ]]; then
    export SDKMAN_CANDIDATES_API="https://api.sdkman.io/2"
    export SDKMAN_CANDIDATES_DIR="$SDKMAN_DIR/candidates"
    export SDKMAN_PLATFORM="$(<$SDKMAN_DIR/var/platform)"
    for _c in $SDKMAN_CANDIDATES_DIR/*/current(N); do
        _n=${${_c:h:t}//-/_}
        export "${(U)_n}_HOME=$_c"
        if [[ -d $_c/bin ]]; then path=($_c/bin $path); else path=($_c $path); fi
    done
    unset _c _n
    _load_sdk() { unfunction sdk; source "$SDKMAN_DIR/bin/sdkman-init.sh" }
    sdk() { _load_sdk; sdk "$@" }
    # Completion only reads files, so it can be registered without loading sdk
    SDKMAN_CANDIDATES_CACHE="$SDKMAN_DIR/var/candidates"
    SDKMAN_CANDIDATES=(${(s:,:)"$(<$SDKMAN_CANDIDATES_CACHE)"})
    (( $+functions[complete] )) || { autoload -Uz bashcompinit && bashcompinit }
    source "$SDKMAN_DIR/contrib/completion/bash/sdk"
fi

_cached_eval thefuck /opt/homebrew/bin/thefuck env TF_SHELL=zsh /opt/homebrew/bin/thefuck --alias

# nvm: the default version goes on PATH now, `nvm` itself loads on first use
export NVM_DIR="$HOME/.nvm"
if [[ -s $NVM_DIR/nvm.sh ]]; then
    export NVM_CD_FLAGS=-q
    # Follow aliases: default -> lts/* -> lts/jod -> v22.17.1
    _v=default
    for _i in {1..5}; do
        [[ -f $NVM_DIR/alias/$_v ]] || break
        _v="$(<$NVM_DIR/alias/$_v)"
    done
    _d=($NVM_DIR/versions/node/v${_v#v}(N/) $NVM_DIR/versions/node/v${_v#v}.*(N/nOn))
    if [[ -n $_d[1] ]]; then
        export NVM_BIN="$_d[1]/bin" NVM_INC="$_d[1]/include/node"
        path=($NVM_BIN $path)
    fi
    unset _v _i _d
    _load_nvm() {
        unfunction nvm
        . "$NVM_DIR/nvm.sh" --no-use
        [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
    }
    nvm() { _load_nvm; nvm "$@" }
    _lazy_nvm() { _load_nvm; _normal }
    compdef _lazy_nvm nvm
fi

# Homebrew
HOMEBREW_NO_ENV_HINTS=1 # Hide the hint
export PATH="/opt/homebrew/bin:$PATH"

# Cling (re-prioritize the self-built cling over Homebrew's, which the Homebrew PATH export above would otherwise shadow)
export PATH="/Users/Lin/Documents/GitHub/cling-build/bin:$PATH"

# Ruby
# export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
# (--no-rehash: `gem install` already rehashes; run `rbenv rehash` by hand if a shim is missing)
_cached_eval rbenv /opt/homebrew/bin/rbenv /opt/homebrew/bin/rbenv init - --no-rehash zsh
