<template>
  <div class="suggestions-wrap" v-show="currentSuggestions.length > 0">
      <ul class="suggestions">
          <li class="suggestion" v-for="s in currentSuggestions" :key="s.name">
              <p>
                  <span :class="{ 'disabled': s.disabled }">
                      {{s.name}}
                  </span>
                  <span class="param"
                  v-for="(p, index) in s.params"
                  :key="index"
                  :class="{ 'disabled': p.disabled }">
                      [{{p.name}}]
                  </span>
              </p>
          </li>
      </ul>
  </div>
</template>

<script>
export default {
    name: "Suggestions",
    props: {
        message: {
            type: String,
            default: ''
        },
        suggestions: {
            type: Array,
            default: () => []
        }
    },
    computed: {
        currentSuggestions() {
            if (this.message === '') {
                return [];
            }
            const currentSuggestions = this.suggestions.filter((s) => {
                if (!s.name.startsWith(this.message)) {
                    const suggestionSplitted = s.name.split(' ');
                    const messageSplitted = this.message.split(' ');
                    for (let i = 0; i < messageSplitted.length; i += 1) {
                        if (i >= suggestionSplitted.length) {
                            return i < suggestionSplitted.length + s.params.length;
                        }
                        if (suggestionSplitted[i] !== messageSplitted[i]) {
                            return false;
                        }
                    }
                }
                return true;
            }).slice(0, 5);

            currentSuggestions.forEach((s) => {
                s.disabled = !s.name.startsWith(this.message);

                s.params.forEach((p, index) => {
                    const wType = (index === s.params.length - 1) ? '.' : '\\S';
                    const regex = new RegExp(`${s.name} (?:\\w+ ){${index}}(?:${wType}*)$`, 'g');

                    p.disabled = this.message.match(regex) == null;
                });
            });
            return currentSuggestions;
        }
    }
}
</script>
