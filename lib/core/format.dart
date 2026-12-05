// Format angka & tanggal gaya Indonesia tanpa dependency intl.
library;

const _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _namaBulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String namaHari(DateTime tanggal) => _namaHari[tanggal.weekday - 1];

// 18000 -> "18.000"
String formatRibuan(num value) {
  final negatif = value < 0;
  final text = value.abs().round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write('.');
    buffer.write(text[i]);
  }
  return '${negatif ? '-' : ''}$buffer';
}

String formatRupiah(num value) => 'Rp${formatRibuan(value)}';

// 4.8 -> "4,8"; 6 -> "6"
String formatDesimal(num value, {int digit = 1}) {
  final bulat = value == value.roundToDouble();
  if (bulat) return value.round().toString();
  return value.toStringAsFixed(digit).replaceAll('.', ',');
}

// "Senin 30 Nov"
String formatTanggalSingkat(DateTime tanggal) =>
    '${namaHari(tanggal)} ${tanggal.day} ${_namaBulan[tanggal.month - 1]}';

// "Selasa 1 Des 2026"
String formatTanggalPanjang(DateTime tanggal) =>
    '${formatTanggalSingkat(tanggal)} ${tanggal.year}';

// DateTime -> "2026-12-05" untuk kolom date Postgres
String formatTanggalDb(DateTime tanggal) =>
    tanggal.toIso8601String().substring(0, 10);

String formatJam(DateTime jam) =>
    '${jam.hour.toString().padLeft(2, '0')}.${jam.minute.toString().padLeft(2, '0')}';

// "09:00:00" / "09:00" -> "09.00"
String formatJamDb(String jam) => jam.substring(0, 5).replaceAll(':', '.');

// Label waktu makan sesuai DBML food_diary.waktu_makan
const waktuMakanLabel = {
  'sarapan': 'Sarapan',
  'makan_siang': 'Makan siang',
  'makan_malam': 'Makan malam',
};

// Waktu makan dari jam saat ini: <11 sarapan, <16 siang, lainnya malam.
String waktuMakanDariJam(DateTime sekarang) {
  if (sekarang.hour < 11) return 'sarapan';
  if (sekarang.hour < 16) return 'makan_siang';
  return 'makan_malam';
}
