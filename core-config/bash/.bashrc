#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Added by LM Studio CLI (lms)
export PATH="$PATH:/home/cole/.lmstudio/bin"
# End of LM Studio CLI section

# Show system info on shell start
if [[ $- == *i* ]]; then
    fastfetch
fi

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/cole/google-cloud-sdk/path.bash.inc' ]; then . '/home/cole/google-cloud-sdk/path.bash.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/home/cole/google-cloud-sdk/completion.bash.inc' ]; then . '/home/cole/google-cloud-sdk/completion.bash.inc'; fi
