# RNAEP, domaći zadatak 3: Razvoj blockchain aplikacija

Pametni ugovor za [PROCES, popuniti kad se izabere tema], urađen u okviru predmeta
Razvoj naprednih aplikacija elektronskog poslovanja (FON, master studije, 2026/27).

## Opis procesa

[Kratak opis procesa, uloga i toka.]

## Tehnologije

- Solidity 0.8.28
- Hardhat 3 (kompajliranje, testovi, deploy)
- Ethers.js v6, Mocha, Chai
- Remix IDE (ručno testiranje)
- Sepolia testna mreža

## Struktura

```
contracts/           pametni ugovori
test/                automatski testovi
ignition/modules/    skripte za deploy
hardhat.config.ts    konfiguracija
```

## Pokretanje

```bash
npm install
npm run compile
npm test
```

## Deploy na Sepolia (opciono)

```bash
npx hardhat keystore set SEPOLIA_RPC_URL
npx hardhat keystore set SEPOLIA_PRIVATE_KEY
npm run deploy:sepolia
```

Adresa ugovora na Sepolia: [popuniti posle deploya]

## Autor

Aleksa Vlaški
