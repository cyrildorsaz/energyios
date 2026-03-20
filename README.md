# Energy Price iOS App

An iOS app with home screen widgets that displays real-time PG&E energy pricing data from the GridX API. Monitor current, lowest, and highest energy prices throughout the day.

## Features

### Main App
- Real-time energy price display for San Francisco (Circuit 024040403)
- Statistics cards showing:
  - Current price
  - Lowest price of the day
  - Highest price of the day
  - Average price
- Interactive chart showing price trends throughout the day
- Pull-to-refresh functionality
- Automatic caching for offline access

### Widgets
The app includes multiple widget sizes:

1. **Small Widget**: Shows current price with lowest and highest
2. **Medium Widget**: Expanded view with all statistics
3. **Large Widget**: Full detailed view with all information
4. **Lock Screen Widgets**:
   - Circular: Current price
   - Rectangular: Current price with high/low
   - Inline: Compact price display

## Requirements

- iOS 17.0 or later
- Xcode 15.0 or later
- Active internet connection for fetching live data
- Apple Developer account for device installation

## Setup Instructions

### 1. Open in Xcode

1. Navigate to the `EnergyPriceApp` folder
2. Double-click `EnergyPriceApp.xcodeproj` to open in Xcode

### 2. Configure Signing

1. In Xcode, select the project in the navigator
2. Select the "EnergyPriceApp" target
3. Go to "Signing & Capabilities" tab
4. Select your Team from the dropdown
5. Xcode will automatically create a bundle identifier (or you can set your own)
6. Repeat steps 2-5 for the "EnergyPriceWidgetExtension" target

### 3. Configure App Groups

The app uses App Groups to share data between the main app and widget:

1. In "Signing & Capabilities" for **EnergyPriceApp** target:
   - The App Group `group.com.energyprice.app` is already configured
   - If you changed the bundle identifier, update the App Group to match: `group.YOUR_BUNDLE_ID`

2. In "Signing & Capabilities" for **EnergyPriceWidgetExtension** target:
   - Ensure the same App Group is configured
   - The group must match exactly between app and widget

3. **Update the code if you changed the App Group**:
   - Open `Shared/EnergyPriceService.swift`
   - Find the line: `"group.com.energyprice.app"`
   - Replace with your App Group identifier in both occurrences

### 4. Build and Run

1. Connect your iPhone via USB or select a simulator
2. Select your device from the device dropdown in Xcode
3. Click the Run button (▶️) or press Cmd+R
4. The app will build and install on your device

### 5. Add Widget to Home Screen

On your iPhone:

1. Long-press on the home screen
2. Tap the "+" button in the top-left corner
3. Search for "Energy Price"
4. Select your preferred widget size
5. Tap "Add Widget"
6. Position the widget where you want it
7. Tap "Done"

### 6. Add Lock Screen Widget (iOS 16+)

1. Long-press on the lock screen
2. Tap "Customize"
3. Tap on the widget area below the time
4. Search for "Energy Price"
5. Select the widget style (Circular, Rectangular, or Inline)
6. Tap outside to save

## Widget Update Frequency

- Widgets update every 15 minutes automatically
- You can also manually refresh by opening the main app
- The widget uses cached data when offline

## Technical Details

### Architecture

- **SwiftUI**: Modern declarative UI framework
- **WidgetKit**: Native iOS widget support
- **App Groups**: Data sharing between app and widget
- **URLSession**: Native networking with async/await
- **Charts Framework**: Native charting (iOS 16+)

### API Integration

The app fetches data from the GridX PG&E pricing API:
- Endpoint: `https://pge-pe-api.gridx.com/v1/getPricing`
- Rate Plan: EV2A
- Circuit: 024040403
- Location: San Francisco
- Market: DAM (Day-Ahead Market)

### Data Flow

1. App/Widget requests data from `EnergyPriceService`
2. Service fetches from GridX API
3. Data is processed and cached to App Group container
4. Widget reads from cache for quick display
5. Widget timeline updates every 15 minutes

## Customization

### Change Location/Circuit

To monitor a different circuit:

1. Open `Shared/EnergyPriceService.swift`
2. Modify these properties:
   ```swift
   private let circuitId = "024040403"  // Your circuit ID
   private let rateName = "EV2A"         // Your rate plan
   ```
3. Update the location display in:
   - `EnergyPriceApp/ContentView.swift`
   - `EnergyPriceWidget/EnergyPriceWidget.swift`

### Adjust Widget Update Frequency

In `EnergyPriceWidget/EnergyPriceWidget.swift`, find this line:

```swift
let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
```

Change the `value: 15` to your preferred interval (in minutes).

## Troubleshooting

### Widget Not Updating

- Open the main app to force a refresh
- Check that App Groups are configured correctly
- Verify the App Group identifier matches in both targets and code

### Build Errors

- Ensure you've selected a valid Team in Signing & Capabilities
- Check that deployment target is iOS 17.0 or later
- Clean build folder: Product > Clean Build Folder (Cmd+Shift+K)

### Network Errors

- Verify your device has internet connectivity
- The API might have rate limits or be temporarily unavailable
- Check cached data will be displayed if available

## Project Structure

```
EnergyPriceApp/
├── EnergyPriceApp/              # Main iOS app
│   ├── EnergyPriceApp.swift     # App entry point
│   ├── ContentView.swift        # Main UI
│   ├── EnergyPriceViewModel.swift # View logic
│   ├── Assets.xcassets/         # App assets
│   ├── Info.plist               # App configuration
│   └── EnergyPriceApp.entitlements
├── EnergyPriceWidget/           # Widget extension
│   ├── EnergyPriceWidget.swift  # Widget implementation
│   ├── Assets.xcassets/         # Widget assets
│   ├── Info.plist               # Widget configuration
│   └── EnergyPriceWidgetExtension.entitlements
├── Shared/                      # Shared code
│   ├── EnergyPriceModel.swift   # Data models
│   └── EnergyPriceService.swift # API service
└── EnergyPriceApp.xcodeproj/    # Xcode project
```

## License

This project uses the GridX PG&E pricing API. Make sure to comply with their terms of service.

## Support

For issues or questions about:
- iOS development: Check Apple Developer Documentation
- GridX API: Refer to GridX API documentation
- This app: Review the code comments and implementation

---

Built with SwiftUI and WidgetKit for iOS 17+
