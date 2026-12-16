#!/usr/bin/env bash
# =====================================================================
# Uji otomatis (black-box) seluruh endpoint REST API Tabungan Wishlist.
#
# Prasyarat : server berjalan (php spark serve) & DemoSeeder sudah dijalankan.
# Pemakaian : bash tests/api_smoke_test.sh [BASE_URL]
#             default BASE_URL = http://localhost:8080/api
# Kebutuhan : curl, python3 (untuk membaca JSON)
# Catatan   : bagian terakhir menguji batas 5 login/menit (429). Tunggu 1 menit
#             sebelum menjalankan ulang skrip ini.
# =====================================================================
set -u
BASE="${1:-http://localhost:8080/api}"
J='Content-Type: application/json'
PASS=0; FAIL=0; TOKEN=''

json() { python3 -c "import sys,json; d=json.load(sys.stdin); print(eval('d'+sys.argv[1]))" "$1" 2>/dev/null; }

# cek <nama> <kode_http_diharapkan> <args curl...>
cek() {
  local nama="$1" expect="$2"; shift 2
  local auth=()
  [ -n "$TOKEN" ] && auth=(-H "Authorization: Bearer $TOKEN")
  BODY=$(curl -s -w '\n%{http_code}' "${auth[@]}" "$@")
  CODE=$(echo "$BODY" | tail -n1); BODY=$(echo "$BODY" | sed '$d')
  if [ "$CODE" = "$expect" ]; then
    PASS=$((PASS+1)); printf '  [LULUS] %-55s %s\n' "$nama" "$CODE"
  else
    FAIL=$((FAIL+1)); printf '  [GAGAL] %-55s dapat %s, harap %s\n          %s\n' "$nama" "$CODE" "$expect" "$BODY"
  fi
}

echo "== Cek server =="
cek 'Cek server (GET /api/) -> 200' 200 "$BASE/"

echo "== Autentikasi =="
cek 'Login password salah -> 401' 401 -X POST "$BASE/auth/login" -H "$J" -d '{"email":"demo@wishlist.test","password":"salah"}'
cek 'Login input kosong -> 400' 400 -X POST "$BASE/auth/login" -H "$J" -d '{}'
cek 'Login akun demo -> 200' 200 -X POST "$BASE/auth/login" -H "$J" -d '{"email":"demo@wishlist.test","password":"password123"}'
TOKEN=$(echo "$BODY" | json "['data']['token']")
EMAIL="uji$(date +%s)@test.id"
cek 'Register email duplikat -> 400' 400 -X POST "$BASE/auth/register" -H "$J" -d '{"name":"Uji","email":"demo@wishlist.test","password":"rahasia1"}'
cek 'Profil (GET /auth/me) -> 200' 200 "$BASE/auth/me"
SAVED=$TOKEN; TOKEN=''
cek 'Akses tanpa token -> 401' 401 "$BASE/wishlists"
TOKEN='token-palsu'
cek 'Akses token palsu -> 401' 401 "$BASE/wishlists"
TOKEN=$SAVED

echo "== Profil (foto & password) =="
# Memakai akun baru agar password akun demo tidak berubah.
DEMO_TOKEN=$TOKEN; TOKEN=''
cek 'Register akun uji profil -> 201' 201 -X POST "$BASE/auth/register" -H "$J" -d "{\"name\":\"Uji Profil\",\"email\":\"$EMAIL\",\"password\":\"rahasia1\"}"
TOKEN=$(echo "$BODY" | json "['data']['token']")
cek 'Ganti password: lama salah -> 400' 400 -X PUT "$BASE/auth/password" -H "$J" -d '{"password_lama":"salah123","password_baru":"rahasia2","konfirmasi_password":"rahasia2"}'
cek 'Ganti password: konfirmasi beda -> 400' 400 -X PUT "$BASE/auth/password" -H "$J" -d '{"password_lama":"rahasia1","password_baru":"rahasia2","konfirmasi_password":"rahasia3"}'
cek 'Ganti password: sama dengan lama -> 400' 400 -X PUT "$BASE/auth/password" -H "$J" -d '{"password_lama":"rahasia1","password_baru":"rahasia1","konfirmasi_password":"rahasia1"}'
cek 'Ganti password: field berupa array -> 400' 400 -X PUT "$BASE/auth/password" -H "$J" -d '{"password_lama":["a"],"password_baru":"rahasia2","konfirmasi_password":"rahasia2"}'
cek 'Ganti password -> 200' 200 -X PUT "$BASE/auth/password" -H "$J" -d '{"password_lama":"rahasia1","password_baru":"rahasia2","konfirmasi_password":"rahasia2"}'
LAMA=$TOKEN; TOKEN=$(echo "$BODY" | json "['data']['token']")
cek 'Token baru setelah ganti password -> 200' 200 "$BASE/auth/me"
SAVED=$TOKEN; TOKEN=$LAMA
cek 'Token lama dicabut setelah ganti password -> 401' 401 "$BASE/auth/me"
TOKEN=$SAVED
cek 'Login dengan password baru -> 200' 200 -X POST "$BASE/auth/login" -H "$J" -d "{\"email\":\"$EMAIL\",\"password\":\"rahasia2\"}"
TOKEN=$(echo "$BODY" | json "['data']['token']")
IMG=$(mktemp --suffix=.png)
python3 -c "import base64,sys;open(sys.argv[1],'wb').write(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='))" "$IMG"
cek 'Upload foto profil -> 200' 200 -X POST "$BASE/auth/foto" -F "foto=@$IMG;type=image/png"
FP=$(echo "$BODY" | json "['data']['foto']")
case "$FP" in uploads/users/*) PASS=$((PASS+1)); echo "  [LULUS] Foto profil tersimpan ($FP)";; *) FAIL=$((FAIL+1)); echo "  [GAGAL] foto profil: $FP";; esac
BIG=$(mktemp --suffix=.png)
python3 -c "import base64,sys;d=base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');open(sys.argv[1],'wb').write(d+b'\0'*(3*1024*1024+10))" "$BIG"
cek 'Upload foto > 3 MB -> 400' 400 -X POST "$BASE/auth/foto" -F "foto=@$BIG;type=image/png"
rm -f "$IMG" "$BIG"
TOKEN=$DEMO_TOKEN

echo "== Wishlist (CRUD) =="
cek 'Daftar wishlist -> 200' 200 "$BASE/wishlists"
cek 'Filter status=tercapai -> 200' 200 "$BASE/wishlists?status=tercapai"
cek 'Filter status tidak valid -> 400' 400 "$BASE/wishlists?status=abc"
cek 'Filter status berupa array -> 400' 400 "$BASE/wishlists?status%5B%5D=x"
cek 'Tambah: data tidak valid -> 400' 400 -X POST "$BASE/wishlists" -H "$J" -d '{"nama_barang":"ab","harga_target":0,"tanggal_target":"2020-01-01"}'
cek 'Tambah: JSON rusak -> 400' 400 -X POST "$BASE/wishlists" -H "$J" -d '{nama'
TGL=$(python3 -c "import datetime;print(datetime.date.today()+datetime.timedelta(days=60))")
cek 'Tambah: nama barang hanya simbol (@@@) -> 400' 400 -X POST "$BASE/wishlists" -H "$J" -d "{\"nama_barang\":\"@@@\",\"harga_target\":1000,\"tanggal_target\":\"$TGL\"}"
cek 'Tambah manual -> 201' 201 -X POST "$BASE/wishlists" -H "$J" -d "{\"nama_barang\":\"Kamera Uji\",\"kategori\":\"Elektronik\",\"harga_target\":1000000,\"tanggal_target\":\"$TGL\"}"
ID=$(echo "$BODY" | json "['data']['id']")
cek 'Tambah hasil ML Kit (sumber_input=ml_scan) -> 201' 201 -X POST "$BASE/wishlists" -H "$J" -d "{\"nama_barang\":\"Label Harga Uji\",\"harga_target\":250000,\"tanggal_target\":\"$TGL\",\"sumber_input\":\"ml_scan\"}"
ID2=$(echo "$BODY" | json "['data']['id']")
cek 'Detail wishlist -> 200' 200 "$BASE/wishlists/$ID"
cek 'Detail tidak ada -> 404' 404 "$BASE/wishlists/999999"
cek 'Ubah harga (PUT) -> 200' 200 -X PUT "$BASE/wishlists/$ID" -H "$J" -d '{"harga_target":800000}'
cek 'Ubah tanpa field -> 400' 400 -X PUT "$BASE/wishlists/$ID" -H "$J" -d '{}'
cek 'Ubah foto lewat JSON -> 400' 400 -X PUT "$BASE/wishlists/$ID" -H "$J" -d '{"foto":"uploads/wishlists/milik-orang-lain.png"}'
cek 'Tambah dengan foto di body (diabaikan) -> 201' 201 -X POST "$BASE/wishlists" -H "$J" -d "{\"nama_barang\":\"Foto Uji\",\"harga_target\":5000,\"tanggal_target\":\"$TGL\",\"foto\":\"uploads/wishlists/milik-orang-lain.png\"}"
FOTO=$(echo "$BODY" | json "['data']['foto']"); ID3=$(echo "$BODY" | json "['data']['id']")
[ "$FOTO" = "None" ] && { PASS=$((PASS+1)); echo "  [LULUS] Field foto dari JSON tidak disimpan"; } || { FAIL=$((FAIL+1)); echo "  [GAGAL] foto seharusnya null, dapat: $FOTO"; }
cek 'Hapus foto (foto: null) -> 200' 200 -X PUT "$BASE/wishlists/$ID3" -H "$J" -d '{"foto":null}'
cek 'Hapus wishlist foto uji -> 200' 200 -X DELETE "$BASE/wishlists/$ID3"

echo "== Setoran & Tarik Dana =="
cek 'Tarik melebihi saldo -> 422' 422 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"tipe":"tarik","nominal":1}'
cek 'Setor nominal tidak valid -> 400' 400 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"nominal":-10}'
BESOK2=$(python3 -c "import datetime;print(datetime.date.today()+datetime.timedelta(days=3))")
cek 'Setor bertanggal masa depan -> 400' 400 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d "{\"nominal\":1000,\"tanggal\":\"$BESOK2\"}"
cek 'Setor melebihi sisa target -> 422' 422 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"nominal":800001}'
cek 'Setor 500.000 -> 201' 201 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"nominal":500000,"catatan":"uji"}'
cek 'Harga target < dana terkumpul -> 400' 400 -X PUT "$BASE/wishlists/$ID" -H "$J" -d '{"harga_target":1000}'
cek 'Setor 300.000 dari scan struk -> 201 (tercapai)' 201 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"nominal":300000,"sumber_input":"ml_scan"}'
STATUS=$(echo "$BODY" | json "['data']['wishlist']['status']")
[ "$STATUS" = "tercapai" ] && { PASS=$((PASS+1)); echo "  [LULUS] Status otomatis berubah menjadi tercapai"; } || { FAIL=$((FAIL+1)); echo "  [GAGAL] Status seharusnya tercapai, dapat: $STATUS"; }
cek 'Setor ke wishlist tercapai -> 422' 422 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"nominal":1}'
cek 'Tarik dana 100.000 -> 201' 201 -X POST "$BASE/wishlists/$ID/savings" -H "$J" -d '{"tipe":"tarik","nominal":100000}'
SID=$(echo "$BODY" | json "['data']['saving']['id']")
cek 'Riwayat setoran -> 200' 200 "$BASE/wishlists/$ID/savings"
cek 'Batalkan transaksi tarik -> 200' 200 -X DELETE "$BASE/wishlists/$ID/savings/$SID"
cek 'Dashboard -> 200' 200 "$BASE/dashboard"

echo "== Hapus =="
cek 'Hapus wishlist -> 200' 200 -X DELETE "$BASE/wishlists/$ID"
cek 'Hapus wishlist ML Kit -> 200' 200 -X DELETE "$BASE/wishlists/$ID2"
cek 'Hapus lagi -> 404' 404 -X DELETE "$BASE/wishlists/$ID"
cek 'Riwayat ikut terhapus -> 404' 404 "$BASE/wishlists/$ID/savings"

echo "== Pembatasan percobaan login (anti brute force) =="
TOKEN=''
for _ in 1 2 3 4 5 6; do
  curl -s -o /dev/null -X POST "$BASE/auth/login" -H "$J" -d '{"email":"demo@wishlist.test","password":"salah"}'
done
cek 'Login ke-7 dalam 1 menit -> 429' 429 -X POST "$BASE/auth/login" -H "$J" -d '{"email":"demo@wishlist.test","password":"salah"}'

echo
echo "Hasil: $PASS lulus, $FAIL gagal"
[ "$FAIL" -eq 0 ]
