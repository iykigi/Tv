# کەناڵە کوردییەکان — بەرنامەی ئایفۆن

بەرنامەیەکی ڕاستەقینەی ئایفۆن و ئایپاد. سایتەکە لە ناو خۆیدایە (فۆڵدەری `Web`)، بۆیە سێرڤەری پێویست نییە. تەنها پەخشەکان ئینتەرنێتیان دەوێت.

- پڕ بە شاشە خۆی دەسوڕێتەوە بۆ ئاسۆیی (landscape)
- وێنە لە وێنە (PiP)، AirPlay، دەنگ لە کاتی قفڵبوونی شاشە
- کاتێک کەناڵێک پەخش دەکرێت شاشەکە ناکوژێتەوە
- لینکی ماڵپەڕی کەناڵەکان لە Safari ـی ناو بەرنامەکە دەکرێنەوە

## ١. دانانی لەسەر GitHub (یەکجار)

لە GitHub ڕیپۆی `iykigi/Tv` (ئامادەیە)، پاشان لە PowerShell:

```powershell
cd C:\Users\nio\Desktop
Expand-Archive "$env:USERPROFILE\Downloads\kurdish-channels-ios.zip" -DestinationPath . -Force
cd kurdish-channels-ios
git init -b main
git add .
git commit -m "iPhone app"
git remote add origin https://github.com/iykigi/Tv.git
git push -u origin main
```

## ٢. دروستکردنی فایلی .ipa

GitHub خۆی دروستی دەکات (نزیکەی ٥ خولەک):
ڕیپۆکە → **Actions** → **Build iPhone app** → دوایین کار → لە خوارەوە **KurdishChannels-ipa** دابەزێنە و zip ـەکەی بکەرەوە → `KurdishChannels.ipa`

## ٣. دامەزراندن لەسەر ئایفۆن لە Windows

1. **iTunes** (لە ماڵپەڕی Apple، نەک Microsoft Store) و **Sideloadly** (sideloadly.io) دابمەزرێنە.
2. ئایفۆنەکە بە کێبڵ ببەستە و «Trust» دابگرە.
3. `KurdishChannels.ipa` ڕابکێشە ناو Sideloadly، Apple ID ـەکەت بنووسە، **Start** دابگرە.
4. لە ئایفۆن: Settings → General → VPN & Device Management → Apple ID ـەکەت → **Trust**.
5. iOS 16 یان نوێتر: Settings → Privacy & Security → **Developer Mode** → On، ئایفۆن دووبارە دەکرێتەوە.

- Apple ID ـی بەخۆڕایی: بەرنامەکە ٧ ڕۆژ کار دەکات، پاشان لە Sideloadly دووبارە Start بکەرەوە (یان Auto-refresh ی Sideloadly چالاک بکە).
- Apple Developer ($99 لە ساڵێکدا): ساڵێک کار دەکات و دەتوانرێت بۆ TestFlight / App Store بنێردرێت.

## نوێکردنەوەی سایتەکە لە ناو بەرنامەکە

کاتێک `kurdish-channels-site.zip` ـی نوێت هەیە:

```powershell
cd C:\Users\nio\Desktop\kurdish-channels-ios
.\scripts\update-web.ps1
git add . ; git commit -m "Update site" ; git push
```

GitHub بەرنامەیەکی نوێ دروست دەکات؛ دووبارە بە Sideloadly دایبنێ.

## Mac ـت هەیە؟

```bash
brew install xcodegen
xcodegen generate
open KurdishChannels.xcodeproj
```

لە Xcode تیمەکەت هەڵبژێرە (Signing & Capabilities) و Run بکە.
