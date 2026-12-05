# Sprout for iPhone

Sprout shows California grid demand and helps households plan when to run flexible appliances. This is the SwiftUI version of [Sprout on Marissa Codes](https://marissacodes.com/sprout), built for a hackathon demo.

## Run in Xcode

1. Open `Sprout.xcodeproj` in Xcode 16 or later.
2. Select the **Sprout** scheme and an iPhone simulator running iOS 17 or later.
3. Press **⌘R**. The simulator needs no API key or development team. For a physical iPhone, select your Apple development team under **Signing & Capabilities**.

## Demo

1. Open **Now** to see the California ISO reading, its timestamp, the percentage of forecast peak, and the NP15 wholesale price when available.
2. Open **Ask Sprout**, choose an appliance, and request a plan. If the grid feed is unavailable, select a labeled planning scenario.
3. Open **Explore** to select a U.S. data center hub and read Sprout’s research milestones.

## Data

The app uses the public grid, appliance planner, and research endpoints at MarissaCodes.com. Gemini credentials stay on the existing server. The app sends the selected appliances and any optional utility details only when the user requests a plan. CAISO provides regional demand. The map identifies known hub locations. The research log uses bundled milestones when the server is unavailable.

CAISO wholesale prices and household utility rates measure different things. Confirm rate windows with your utility.
