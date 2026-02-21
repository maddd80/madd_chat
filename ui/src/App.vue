<template>
  <div id="app">
      <div class="chat-window" :style="style" :class="{ 'fadeOutUp animated': !showWindow, 'hidden': shouldHide }">
          <div class="chat-messages" ref="messages">
              <MessageItem v-for="(msg, index) in messages"
                  :templates="templates"
                  :multiline="msg.multiline"
                  :args="msg.args"
                  :color="msg.color"
                  :template="msg.template"
                  :template-id="msg.templateId"
                  :key="index">
              </MessageItem>
          </div>
      </div>
      <div class="chat-input" v-show="showInput">
          <div class="input-wrap">
              <span class="prefix">
                  <img src="/loading.gif" id="iconpng" alt="BScript">
              </span>

              <input
              v-model="message"
              ref="input"
              type="text"
              placeholder="Enter Command"
              autofocus
              spellcheck="false"
              @keyup.esc="hideInput(true)"
              @keyup="keyUp"
              @keydown="keyDown"
              @keypress.enter.prevent="send"
              :maxlength="activeMaxLength ? activeMaxLength + commandPrefixLength : null"
              >

              <span class="max-length" v-if="activeMaxLength">
                  {{ paramLength }} / {{ activeMaxLength }}   
              </span>
          </div>
          <Suggestions :message="message" :suggestions="suggestions" />
      </div>
  </div>
</template>

<script>
import MessageItem from './components/MessageItem.vue'
import Suggestions from './components/Suggestions.vue'

export default {
    name: 'App',
    components: {
        MessageItem,
        Suggestions
    },
    data() {
        return {
            style: {
                background: '#00000028',
                width: '38%',
                height: '27%',
            },
            showInput: false,
            showWindow: false,
            shouldHide: true,
            backingSuggestions: [],
            removedSuggestions: [],
            templates: {
                'default': '<div class="chat-message">OOC {0}: {1}</div>',
                'defaultAlt': '{0}',
                'print': '<pre>{0}</pre>',
                'example:important': '<h1>^2{0}</h1>'
            },
            message: '',
            messages: [],
            oldMessages: [],
            oldMessagesIndex: -1,
            tplBackups: [],
            msgTplBackups: []
        };
    },
    unmounted() {
        clearInterval(this.focusTimer);
        window.removeEventListener('message', this.listener);
    },
    mounted() {
        if (window.post === undefined) {
             window.post = (url, data) => {
                var request = new XMLHttpRequest();
                request.open('POST', url, true);
                request.setRequestHeader('Content-Type', 'application/json; charset=UTF-8');
                request.send(data);
             }
        }
        window.post(`https://${GetParentResourceName()}/loaded`, JSON.stringify({}));
        this.listener = (event) => {
            const item = event.data || event.detail; //'detail' is for debuging via browsers
            if (item && item.type && this[item.type]) {
                this[item.type](item);
            }
        };
        window.addEventListener('message', this.listener);
    },
    watch: {
        messages: {
            handler() {
                if (this.showWindowTimer) {
                    clearTimeout(this.showWindowTimer);
                }
                this.showWindow = true;
                this.resetShowWindowTimer();
            
                this.$nextTick(() => {
                    setTimeout(() => {
                        if (this.$refs.messages) {
                            this.$refs.messages.scrollTop = this.$refs.messages.scrollHeight;
                        }
                    }, 50);
                });
            },
            deep: true
        }
    },
    computed: {
        suggestions() {
            return this.backingSuggestions.filter((el) => this.removedSuggestions.indexOf(el.name) <= -1);
        },
        activeSuggestion() {
            return this.suggestions.find(s => this.message.startsWith(s.name)) || null;
        },
        activeMaxLength() {
            if (!this.activeSuggestion) return null;
            const param = this.activeSuggestion.params && this.activeSuggestion.params[0];
            return param && param.max_length ? param.max_length : null;
        },
        paramText() {
            if (!this.activeSuggestion) return '';
            const prefix = this.activeSuggestion.name + ' ';
            if (this.message.startsWith(prefix)) {
                return this.message.slice(prefix.length);
            }
            return '';
        },
        paramLength() {
            return this.paramText.length;
        },
        commandPrefixLength() {
            return this.activeSuggestion ? this.activeSuggestion.name.length + 1 : 0;
        }
    },
    methods: {
        ON_SCREEN_STATE_CHANGE({ shouldHide }) {
            this.shouldHide = shouldHide;
        },
        ON_OPEN() {
            this.showInput = true;
            this.showWindow = true;
            if (this.showWindowTimer) {
                clearTimeout(this.showWindowTimer);
            }
            this.focusTimer = setInterval(() => {
                if (this.$refs.input) {
                    this.$refs.input.focus();
                } else {
                    clearInterval(this.focusTimer);
                }
            }, 100);
        },
        ON_MESSAGE({ message }) {
            this.messages.push(message);
        },
        ON_CLEAR() {
            this.messages = [];
            this.oldMessages = [];
            this.oldMessagesIndex = -1;
        },
        ON_SUGGESTION_ADD({ suggestion }) {
            const duplicateSuggestion = this.backingSuggestions.find(a => a.name == suggestion.name);
            if (duplicateSuggestion) {
                if (suggestion.help || suggestion.params) {
                    duplicateSuggestion.help = suggestion.help || "";
                    duplicateSuggestion.params = suggestion.params || [];
                }
                return;
            }
            if (!suggestion.params) {
                suggestion.params = [];
            }

            if (this.removedSuggestions.find(a => a.name == suggestion.name)) {
                this.removedSuggestions.splice(this.removedSuggestions.indexOf(suggestion.name), 1)
            }

            this.backingSuggestions.push(suggestion);
        },
        ON_SUGGESTION_REMOVE({ name }) {
            if (this.removedSuggestions.indexOf(name) <= -1) {
                this.removedSuggestions.push(name);
            }
        },
        ON_COMMANDS_RESET() {
            this.removedSuggestions = [];
            this.backingSuggestions = [];
        },
        ON_TEMPLATE_ADD({ template }) {
            if (this.templates[template.id]) {
                this.warn(`Tried to add duplicate template '${template.id}'`)
            } else {
                this.templates[template.id] = template.html;
            }
        },
        ON_UPDATE_THEMES({ themes }) {
            this.removeThemes();
            // setThemes doesn't fully make sense in non-CDN Vue if trying to insert styles to head, 
            // but we can leave it intact
            this.setThemes(themes);
        },
        removeThemes() {
            for (let i = 0; i < document.styleSheets.length; i++) {
                const styleSheet = document.styleSheets[i];
                if (!styleSheet || !styleSheet.ownerNode) continue;
                const node = styleSheet.ownerNode;

                if (node.getAttribute('data-theme')) {
                    node.parentNode.removeChild(node);
                }
            }

            this.tplBackups.reverse();

            for (const [elem, oldData] of this.tplBackups) {
                if (elem) elem.innerText = oldData;
            }

            this.tplBackups = [];

            this.msgTplBackups.reverse();

            for (const [id, oldData] of this.msgTplBackups) {
                this.templates[id] = oldData;
            }

            this.msgTplBackups = [];
        },
        setThemes(themes) {
            for (const [id, data] of Object.entries(themes)) {
                if (data.style) {
                    const style = document.createElement('style');
                    style.type = 'text/css';
                    style.setAttribute('data-theme', id);
                    style.appendChild(document.createTextNode(data.style));

                    document.head.appendChild(style);
                }

                if (data.styleSheet) {
                    const link = document.createElement('link');
                    link.rel = 'stylesheet';
                    link.type = 'text/css';
                    link.href = data.baseUrl + data.styleSheet;
                    link.setAttribute('data-theme', id);

                    document.head.appendChild(link);
                }

                if (data.templates) {
                    for (const [tplId, tpl] of Object.entries(data.templates)) {
                        const elem = document.getElementById(tplId);

                        if (elem) {
                            this.tplBackups.push([elem, elem.innerText]);
                            elem.innerText = tpl;
                        }
                    }
                }

                if (data.script) {
                    const script = document.createElement('script');
                    script.type = 'text/javascript';
                    script.src = data.baseUrl + data.script;

                    document.head.appendChild(script);
                }

                if (data.msgTemplates) {
                    for (const [tplId, tpl] of Object.entries(data.msgTemplates)) {
                        this.msgTplBackups.push([tplId, this.templates[tplId]]);
                        this.templates[tplId] = tpl;
                    }
                }
            }
        },
        warn(msg) {
            this.messages.push({
                args: [msg],
                template: '^3<b>CHAT-WARN</b>: ^0{0}',
            });
        },
        clearShowWindowTimer() {
            clearTimeout(this.showWindowTimer);
        },
        resetShowWindowTimer() {
            this.clearShowWindowTimer();
            this.showWindowTimer = setTimeout(() => {
                if (!this.showInput) {
                    this.showWindow = false;
                }
            }, 5000);
        },
        keyUp() {
            this.resize();
        },
        keyDown(e) {
            if (e.which === 38 || e.which === 40) {
                e.preventDefault();
                this.moveOldMessageIndex(e.which === 38);
            } else if (e.which == 33) {
                var buf = document.getElementsByClassName('chat-messages')[0];
                if (buf) buf.scrollTop = buf.scrollTop - 100;
            } else if (e.which == 34) {
                var buf = document.getElementsByClassName('chat-messages')[0];
                if (buf) buf.scrollTop = buf.scrollTop + 100;
            }
        },
        moveOldMessageIndex(up) {
            if (up && this.oldMessages.length > this.oldMessagesIndex + 1) {
                this.oldMessagesIndex += 1;
                this.message = this.oldMessages[this.oldMessagesIndex];
            } else if (!up && this.oldMessagesIndex - 1 >= 0) {
                this.oldMessagesIndex -= 1;
                this.message = this.oldMessages[this.oldMessagesIndex];
            } else if (!up && this.oldMessagesIndex - 1 === -1) {
                this.oldMessagesIndex = -1;
                this.message = '';
            }
        },
        resize() {
            const input = this.$refs.input;
            if (input) {
                input.style.height = '5px';
                input.style.height = `${input.scrollHeight + 2}px`;
            }
        },
        send(e) {
            if (this.message !== '') {
                window.post(`https://${GetParentResourceName()}/chatResult`, JSON.stringify({
                    message: this.message,
                }));
                this.oldMessages.unshift(this.message);
                this.oldMessagesIndex = -1;
                this.hideInput();
            } else {
                this.hideInput(true);
            }
        },
        hideInput(canceled = false) {
            if (canceled) {
                window.post(`https://${GetParentResourceName()}/chatResult`, JSON.stringify({ canceled }));
            }
            this.message = '';
            this.showInput = false;
            clearInterval(this.focusTimer);
            this.resetShowWindowTimer();
        },
    },
};
</script>

<style>
@import './assets/styles.css';
@import './assets/animate.min.css';

body {
    background: transparent !important;
}
</style>
