# Romano Islam za iPhone

Projekt za Romano Islam 1.0 koristi Bundle ID `de.romano-islam.app`.
Sadržaj učitava s `https://app.romano-islam.de`. iPhone verzija ima oznake
stranica spremljene na uređaju, dijeljenje stranice i ponovni pokušaj učitavanja.
Probna verzija blokira poznate putanje do Stripe naplate. Prijavu i reprodukciju
zvuka treba provjeriti na stvarnom iPhoneu.

## Prva provjera iz Windowsa

1. U GitHub Desktopu otvori repozitorij **Romano-Islam-**. Iz grane **main**
   napravi novu granu **ios-testflight**.
2. Raspakuj ZIP. Kopiraj folder **.github** iz ZIP-a u glavni folder
   repozitorija, da se postojeći i novi folder spoje.
3. U GitHub Desktopu potvrdi da su sve promjene u **.github/ios** ili u
   **.github/workflows/ios-build.yml**. Upiši **Dodaj iOS projekat** u
   **Summary**, napravi commit i klikni **Publish branch** ili **Push origin**.
4. Na GitHubu otvori **Actions → Romano Islam iOS**. Na ovoj grani push
   pokreće provjeru kompilacije za iPhone Simulator. Za nju ne trebaju Apple
   ključevi i taj rezultat se ne šalje Appleu.

## Potpisivanje i TestFlight

Za ručno slanje s GitHuba workflow mora biti dostupan na zadanoj grani
repozitorija. Slanje se pokreće u **Actions → Romano Islam iOS → Run workflow**
tek kada je označeno **Upload signed build to App Store Connect**.

GitHub Actions okruženje **ios-testflight** koristi ove tajne:

| Tajna | Vrijednost |
| --- | --- |
| `IOS_DISTRIBUTION_P12` | Apple Distribution certifikat s privatnim ključem, kao Base64 za .p12 |
| `IOS_DISTRIBUTION_PASSWORD` | Lozinka za .p12 |
| `IOS_PROVISIONING_PROFILE` | App Store Connect profil za de.romano-islam.app, kao Base64 |
| `ASC_KEY_ID` | ID App Store Connect API ključa |
| `ASC_ISSUER_ID` | Issuer ID pripadajućeg team API ključa |
| `ASC_PRIVATE_KEY` | Cijeli sadržaj App Store Connect .p8 ključa |

Poslije obrade od strane Applea, build se pojavljuje u App Store Connectu
pod **Romano Islam → TestFlight**. Odatle se dodaje internim testerima.

Na Macu se projekt može otvoriti preko `RomanoIslam.xcodeproj`. Za potpisivanje
u Xcodeu odaberi svoj Apple Developer tim u **Signing & Capabilities**.
Nova ikonica aplikacije.
