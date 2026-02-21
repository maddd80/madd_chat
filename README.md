# Madd Chat

A modern, highly optimized Vue 3 + Vite chat resource for RedM, designed with a premium, neutral Wild West aesthetic. This chat system supports multiple frameworks out of the box and features dynamic 3D text floating above players for roleplay commands like `/me`, `/do`, and `/whisper`.

## Features
- **Vue 3 & Vite Build**: Incredibly fast and lightweight UI.
- **Wild West Aesthetic**: Beautifully styled using the rustic `Rokkitt` font, parchment text colors, and dark leather/charcoal interface boxes.
- **Framework Agnostic support**: Works natively with **VORP Core** and **RSG Core**.
- **Roleplay Commands**:
  - `/me [text]`: Describe your character's actions in the third person. Displays as 3D text floating above your character's head for nearby players.
  - `/do [text]`: Describe an action or event that occurs in your environment. Also displays as 3D text.
  - `/whisper [player ID] [text]`: Send a private message or whisper to a player near you.
  - `/ooc [text]`: Global Out of Character chat.
  - `/cclear`: Clear the chat history just for your screen.
- **Auto-complete Suggestions**: Clean and responsive autocomplete dropdown for all registered server commands.
- **Message History**: Press the `Up` and `Down` arrow keys while focused on the input box to cycle through previously sent commands/messages.
- **Theme Support**: Natively supports appending custom server themes.

## Installation
1. Download or clone this repository into your `resources` folder.
2. If you intend to modify the UI, navigate to the `ui` directory and run `npm install` followed by `npm run build`.
3. Configuration:
   - Ensure you set your framework in `config.lua` (e.g., `Config.Framework = "VORP"` or `"RSG"`).
4. Add `ensure madd_chat` to your `server.cfg`. Make sure to turn off or comment out the default RedM `chat` resource if you are replacing it.

## Development
To modify the Vue 3 interface:
1. `cd ui`
2. `npm install`
3. Launch your dev environment or just run `npm run build` to compile the changes to the `ui/dist` folder, which is where the resource pulls the UI from.

## Framework Setup
Inside `framework.lua`, `GetName(src)` handles fetching the character's first and last name.
Currently, the script supports:
- **VORP Core**
- **RSG Core**

To add another framework, simply add an `elseif Config.Framework == "YOUR_FRAMEWORK"` block inside `framework.lua` and return the character's full name.
