"""
Impor NIK warga ke Firestore (koleksi `nik_terdaftar`).
Document ID = NIK 16 digit — sama seperti yang dibaca AuthController.cekNik().

Pemakaian:
    pip install firebase-admin
    python import_nik.py serviceAccountKey.json nik_seed.csv

CSV: kolom `nik` (16 digit, wajib) dan `nama` (opsional, catatan internal).
Tips: simpan kolom NIK sebagai TEKS di Excel agar tidak berubah menjadi 3.6E+15.
Skrip memakai merge, jadi penanda `dipakai_uid` pada NIK yang sudah dipakai tidak terhapus.
"""
import csv
import re
import sys

import firebase_admin
from firebase_admin import credentials, firestore


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit("Pemakaian: python import_nik.py <serviceAccountKey.json> <data.csv>")

    firebase_admin.initialize_app(credentials.Certificate(sys.argv[1]))
    db = firestore.client()
    col = db.collection("nik_terdaftar")

    batch, antre, ok, lewati = db.batch(), 0, 0, 0
    with open(sys.argv[2], newline="", encoding="utf-8-sig") as f:
        for baris, row in enumerate(csv.DictReader(f), start=2):
            nik = re.sub(r"\D", "", row.get("nik") or "")
            if len(nik) != 16:
                print(f"Baris {baris}: NIK '{row.get('nik')}' bukan 16 digit — dilewati")
                lewati += 1
                continue
            data = {"aktif": True}
            nama = (row.get("nama") or "").strip()
            if nama:
                data["nama"] = nama
            batch.set(col.document(nik), data, merge=True)
            antre += 1
            ok += 1
            if antre == 400:  # batas Firestore 500 operasi per batch
                batch.commit()
                batch, antre = db.batch(), 0
    if antre:
        batch.commit()
    print(f"Selesai: {ok} NIK diimpor, {lewati} dilewati.")


if __name__ == "__main__":
    main()
