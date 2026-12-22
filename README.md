# RNAEP, domaći zadatak 3: Razvoj blockchain aplikacija

Escrow pametni ugovor za freelance poslove sa isplatom po fazama, urađen u okviru predmeta
Razvoj naprednih aplikacija elektronskog poslovanja (FON, master studije, 2026/27).

## Opis procesa

Naručilac otvara posao sa listom faza i iznosima i uplaćuje ukupnu sumu u ugovor. Izvođač
prihvata posao i predaje fazu po fazu tako što pošalje heš isporuke (sam fajl šalje naručiocu
van lanca). Naručilac fazu odobrava ili otvara spor, koji rešava arbitar. Ako naručilac ne
reaguje u roku za proveru, izvođač sam naplaćuje fazu. Novac za faze koje nisu počele naručilac
povlači ako otkaže posao. Sve isplate idu preko withdraw patterna.

Uloge: naručilac, izvođač, arbitar.

## Tehnologije

- Solidity 0.8.28
- Hardhat 3 (kompajliranje)
- Remix IDE (ručno testiranje)

## Struktura

```
contracts/FreelanceEscrow.sol   pametni ugovor
hardhat.config.ts               konfiguracija
```

## Pokretanje

```bash
npm install
npm run compile
```

## Autor

Aleksa Vlaški
