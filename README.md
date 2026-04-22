# WoundChecker / WoundWatch

Flutter/Android mobile app for tracking post-surgical wound healing using:
- daily standardized photos (camera + prior-photo ghost overlay)
- daily symptom logging + red-flag warnings
- local-only storage (privacy)
- exportable PDF timeline report for clinicians

## Run

```bash
flutter pub get
flutter run
```

## Demo script (2–3 minutes)

1. **Capture a photo** (Camera tab) and align using the **ghost overlay**.
2. After capture, the app opens **Symptoms** automatically:
   - fill pain/redness/heat/discharge/temperature
   - tap **Save symptoms** → app jumps to **Timeline**
3. In **Timeline**, open a day to show:
   - the photo
   - the symptom summary for that date
4. **Compare**: long-press two dates → tap **Compare** → side-by-side view (swap/reset zoom).
5. **Export PDF**: tap the PDF icon in Timeline → optionally fill cover info (patient name/ID/notes) → **Share** or **Print/Save**.

## Manual testing checklist

- **Camera**
  - permission prompt works
  - capture saves photo persistently (survives app restart)
  - overlay controls: enable/disable, opacity, drag/pinch/rotate, reset
- **Symptoms**
  - logging persists (survives app restart)
  - red-flag warning appears for risky inputs
  - save sends you to Timeline
  - “Redo photo” overwrites that day’s photo
- **Timeline**
  - list ordering correct
  - detail screen shows symptoms for that date
  - compare selection limited to two items
- **PDF**
  - export works for all/last 7/14/30 selections
  - cover page (optional) shows patient info + notes
  - handles missing image file gracefully

## Reset app data (for fresh testing)

On Android: **Settings → Apps → WoundWatch/WoundChecker → Storage → Clear data**.
