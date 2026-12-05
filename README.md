# Sprout Grid

Sprout shows California’s grid demand and wholesale price tiers and helps households pick a time to run appliances. This is the SwiftUI project for iPhone and iPad, built for the [Draki Pink Hackathon](https://luma.com/8itaqp8x).

## Try the beta

**Sprout Grid 1.0 (build 10)** is available to Sprout Internal testers. [Download Apple’s TestFlight app](https://apps.apple.com/us/app/testflight/id899247664), then open your Sprout invitation or select Sprout Grid in TestFlight to install or update.

The web dashboard and screenshots are open to everyone. [Open the live dashboard](https://marissacodes.com/sprout) · [See the app preview](https://marissacodes.com/sprout?view=app)

## Screenshots

### Website

![Sprout’s live website dashboard with the California grid reading and a U.S. data center map](docs/screenshots/website.jpg)

### iPad and Mac

| iPad beta | Mac Catalyst development preview |
| --- | --- |
| <img src="docs/screenshots/ipad.png" width="330" alt="About Sprout on iPad with Marissa’s story and both photos"> | <img src="docs/screenshots/mac.png" width="480" alt="Sprout running on Mac with a medium California wholesale price and current demand"> |

## Why I built Sprout

I grew up in Maryland and worked on FDA research into hydroponics and aquaponics in college. When my hometown turned down a proposed data center, I wanted a clear explanation of what it would mean for our community and the grid. I study the grid at UC Berkeley and built Sprout to explain it in plain English so people can make everyday decisions about when to use power.

<img src="docs/screenshots/marissa-greenhouse.webp" width="200" alt="Marissa in a lab coat among greenhouse plants"> <img src="docs/screenshots/marissa-goat.webp" width="200" alt="Marissa holding a young goat in Maryland">

- **Marissa Curry** · Founder & Builder
- **Sarthak Chauhan** · Hackathon Partner

## Run in Xcode

1. Open `Sprout.xcodeproj` in Xcode 16 or later.
2. Select the **Sprout** scheme and an iPhone or iPad simulator running iOS 17 or later.
3. Press **⌘R**. The simulator needs no API key or development team. For a physical iPhone, select your Apple development team under **Signing & Capabilities**.

## TestFlight walkthrough

1. Open **Now** to see the California ISO reading and the NP15 wholesale price when available. Scroll to **About Sprout** for the founder story.
2. Open **Ask Sprout**, choose an appliance and planner model, and request a plan. The result shows the model and the round-trip time. If the grid feed is unavailable, select a labeled planning scenario.
3. Open **Data Centers** to browse the U.S. directory and read the daily energy facts.
4. Open **Study** to see how the household pilot compares peak electricity use before and during the trial.

## Data

The app uses the public grid, appliance planner, and research endpoints at MarissaCodes.com. Select GPT-6 Luna via Runware, OpenAI, or NYTE TrustedRouter, or select Gemini. Use the same appliance and grid scenario to compare response times. **Auto** tries configured providers in that order until one returns a plan. The app sends the selected appliances and any optional utility details only when you request a plan.

Planner credentials stay on the web server. Set the relevant key as a sensitive Production variable in the Marissa Codes Vercel project, then redeploy.

| Planner | Server variable |
| --- | --- |
| [Runware](https://runware.ai/docs/models/openai-gpt-6-luna) | `RUNWARE_API_KEY` |
| [OpenAI](https://developers.openai.com/api/docs/models/gpt-6-luna) | `OPENAI_API_KEY` |
| [NYTE TrustedRouter](https://trustedrouter.com/docs) | `TRUSTEDROUTER_API_KEY` |
| Gemini | `GEMINI_API_KEY` (existing) |

CAISO provides regional demand. The map identifies known hub locations. The research log uses bundled milestones when the server is unavailable.

CAISO wholesale prices and household utility rates measure different things. Confirm rate windows with your utility.
