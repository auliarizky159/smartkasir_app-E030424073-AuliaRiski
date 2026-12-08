
// Helper Utilitas Minggu 15:
// 1. Render Foto Produk (Base64 dan Network)
// 2. Generator Struk Thermal 58mm (ESC/POS 32 Karakter)
// 3. Ekspor Laporan Rekapitulasi Penjualan CSV

import 'dart:convert';


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
  // Format mata uang Rupiah.
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // ============================================================
  // 1. RENDERER GAMBAR PRODUK LINTAS-PLATFORM
  // ============================================================

  static Widget buildProductImage(
    String gambarUrl, {
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
  }) {
    final fallbackBox = Container(
      height: height,
      width: width,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 36,
        color: Colors.grey,
      ),
    );

    if (gambarUrl.trim().isEmpty) {
      return fallbackBox;
    }

    // Jika gambar berasal dari kamera atau galeri (Base64).
    if (gambarUrl.startsWith('data:image')) {
      try {
        final commaIdx = gambarUrl.indexOf(',');

        final b64Payload = commaIdx != -1
            ? gambarUrl.substring(commaIdx + 1)
            : gambarUrl;

        final Uint8List bytes = base64Decode(b64Payload);

        return Image.memory(
          bytes,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (_, _, _) => fallbackBox,
        );
      } catch (_) {
        return fallbackBox;
      }
    }

    // Jika gambar berasal dari URL internet.
    return Image.network(
      gambarUrl,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (_, _, _) => fallbackBox,
    );
  }

  // ============================================================
  // 2. MEMUAT IDENTITAS TOKO DARI SHAREDPREFERENCES
  // ============================================================

  static Future<Map<String, String>> loadProfilToko() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'nama_toko': prefs.getString('nama_toko') ?? 'SmartKasir Poliban',
      'alamat_toko': prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin',
      'no_wa': prefs.getString('no_wa') ?? '081234567890',
      'footer_struk': prefs.getString('footer_struk') ??
          'Terima Kasih Atas Kunjungan Anda! Barang yang sudah dibeli tidak dapat ditukar.',
    };
  }

  // Membuat teks rata tengah dengan panjang 32 karakter.
  static String _center32(String text) {
    final clean = text.trim();

    if (clean.length >= 32) {
      return clean.substring(0, 32);
    }

    final padLeft = ((32 - clean.length) ~/ 2) + clean.length;

    return clean.padLeft(padLeft).padRight(32);
  }

  // Membuat teks rata kiri dan kanan dengan panjang 32 karakter.
  static String _leftRight32(String left, String right) {
    final safeRight = right.length > 31
        ? right.substring(0, 31)
        : right;

    final maxLeft = 32 - safeRight.length - 1;

    final safeLeft = left.length > maxLeft
        ? left.substring(0, maxLeft)
        : left;

    final spaces = 32 - safeLeft.length - safeRight.length;

    return '$safeLeft${' ' * spaces}$safeRight';
  }

  // ============================================================
  // 3. GENERATOR TEKS STRUK THERMAL 58MM (32 KARAKTER)
  // ============================================================

  static String generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    required Map<String, String> profilToko,
  }) {
    final sb = StringBuffer();

    final namaToko =
        profilToko['nama_toko'] ?? 'SmartKasir Poliban';

    final alamatToko =
        profilToko['alamat_toko'] ?? 'Banjarmasin';

    final noWa =
        profilToko['no_wa'] ?? '081234567890';

    final footerStruk =
        profilToko['footer_struk'] ?? 'Terima Kasih!';

    // Mengubah format tanggal transaksi.
    String tglFormatted = transaksi.tanggalTransaksi;

    try {
      final dt = DateTime.parse(transaksi.tanggalTransaksi);

      tglFormatted = DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      // Menggunakan tanggal asli jika format tidak dapat dibaca.
    }

    // Identitas toko.
    sb.writeln('================================');
    sb.writeln(_center32(namaToko.toUpperCase()));
    sb.writeln(_center32(alamatToko));
    sb.writeln(_center32('WA: $noWa'));
    sb.writeln('================================');

    // Informasi transaksi.
    sb.writeln(
      _leftRight32('No Faktur:', transaksi.nomorFaktur),
    );

    sb.writeln(
      _leftRight32('Tanggal:', tglFormatted),
    );

    sb.writeln(
      _leftRight32('Kasir:', transaksi.namaKaryawan ?? 'Kasir'),
    );

    sb.writeln(
      _leftRight32(
        'Pelanggan:',
        transaksi.namaPelanggan ?? 'Umum',
      ),
    );

    sb.writeln(
      _leftRight32('Metode:', transaksi.metodePembayaran),
    );

    sb.writeln('--------------------------------');

    // Daftar produk yang dibeli.
    for (final item in details) {
      final nama = item.namaProduk.length > 32
          ? item.namaProduk.substring(0, 32)
          : item.namaProduk;

      sb.writeln(nama);

      final qtyHarga =
          '  ${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}';

      final subStr = _currency.format(item.subtotal);

      sb.writeln(_leftRight32(qtyHarga, subStr));
    }

    sb.writeln('--------------------------------');

    // Rincian pembayaran.
    sb.writeln(
      _leftRight32('Total Item:', '${transaksi.totalItem} Pcs'),
    );

    sb.writeln(
      _leftRight32(
        'TOTAL TAGIHAN:',
        _currency.format(transaksi.totalBelanja),
      ),
    );

    sb.writeln(
      _leftRight32(
        'TUNAI/BAYAR:',
        _currency.format(transaksi.nominalBayar),
      ),
    );

    sb.writeln(
      _leftRight32(
        'KEMBALIAN:',
        _currency.format(transaksi.nominalKembali),
      ),
    );

    // Penutup struk.
    sb.writeln('================================');
    sb.writeln(_center32(footerStruk));
    sb.writeln(_center32('*** LUNAS & SAH ***'));

    return sb.toString();
  }

  // ============================================================
  // 4. GENERATOR LAPORAN REKAPITULASI PENJUALAN CSV
  // ============================================================

  static String generateCsvReport(List<Transaksi> listTransaksi) {
    final sb = StringBuffer();

    // Header kolom CSV.
    sb.writeln(
      'Nomor Faktur,Tanggal Transaksi,Kasir,Pelanggan,'
      'Metode Pembayaran,Total Item,Total Belanja (Rp),'
      'Nominal Bayar (Rp),Kembalian (Rp)',
    );

    // Mengambil data setiap transaksi.
    for (final t in listTransaksi) {
      final kasir =
          (t.namaKaryawan ?? 'Ahmad Kasir').replaceAll(',', ' ');

      final plg =
          (t.namaPelanggan ?? 'Pelanggan Umum').replaceAll(',', ' ');

      sb.writeln(
        '${t.nomorFaktur},'
        '${t.tanggalTransaksi},'
        '$kasir,'
        '$plg,'
        '${t.metodePembayaran},'
        '${t.totalItem},'
        '${t.totalBelanja.toInt()},'
        '${t.nominalBayar.toInt()},'
        '${t.nominalKembali.toInt()}',
      );
    }

    return sb.toString();
  }

  // ============================================================
  // 5. DIALOG PREVIEW STRUK THERMAL 58MM
  // ============================================================

  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final profilToko = await loadProfilToko();

    final teksStruk = generateThermalText58mm(
      transaksi: transaksi,
      details: details,
      profilToko: profilToko,
    );

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF8FAFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Row(
            children: [
              Icon(
                Icons.print_outlined,
                color: Color(0xFF1E3A8A),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Struk Thermal 58mm (ESC/POS)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),

          // Simulasi tampilan kertas thermal.
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.grey.shade300,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: SelectableText(
                    teksStruk,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 11.5,
                      height: 1.35,
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Format monospaced 32-kolom standar '
                  'printer Bluetooth Thermal 58mm.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          actionsAlignment: MainAxisAlignment.spaceBetween,

          actions: [
            // Tombol salin teks struk.
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text(
                'Salin',
                style: TextStyle(fontSize: 12),
              ),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: teksStruk),
                );

                if (!ctx.mounted) return;

                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Teks struk thermal berhasil disalin ke Clipboard!',
                    ),
                    backgroundColor: Color(0xFF1E3A8A),
                  ),
                );
              },
            ),

            // Tombol mengirim struk ke WhatsApp.
            TextButton.icon(
              icon: const Icon(
                Icons.chat_outlined,
                size: 16,
                color: Colors.green,
              ),
              label: const Text(
                'Kirim WA',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent(
                  '```\n$teksStruk\n```',
                );

                final waUri = Uri.parse(
                  'https://wa.me/?text=$encoded',
                );

                await launchUrl(
                  waUri,
                  mode: LaunchMode.externalApplication,
                );
              },
            ),

            // Tombol simulasi cetak thermal Bluetooth.
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              icon: const Icon(
                Icons.bluetooth_connected,
                size: 16,
              ),
              label: const Text(
                'Cetak 58mm',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mengirim byte stream ESC/POS '
                      '(${transaksi.nomorFaktur}) '
                      'ke Printer Thermal 58mm...',
                    ),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // 6. DIALOG EKSPOR LAPORAN REKAPITULASI PENJUALAN CSV
  // ============================================================

  static Future<void> showCsvExportDialog(
    BuildContext context, {
    required List<Transaksi> listTransaksi,
  }) async {
    final csvData = generateCsvReport(listTransaksi);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Row(
            children: [
              Icon(
                Icons.table_view,
                color: Color(0xFF1E3A8A),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ekspor Rekap Penjualan (CSV)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),

          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${listTransaksi.length} faktur '
                  'siap diekspor ke Excel / Google Sheets:',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 10),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    csvData,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10.5,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ),
              ],
            ),
          ),

          actions: [
            // Tombol menutup dialog.
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),

            // Tombol mengirim rekap melalui WhatsApp.
            TextButton.icon(
              icon: const Icon(
                Icons.share,
                size: 16,
                color: Colors.green,
              ),
              label: const Text(
                'Kirim WA Owner',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent(
                  'Rekap Penjualan CSV SmartKasir:\n\n$csvData',
                );

                final uri = Uri.parse(
                  'https://wa.me/?text=$encoded',
                );

                await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
              },
            ),

            // Tombol menyalin data CSV.
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin CSV'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: csvData),
                );

                if (!ctx.mounted) return;

                Navigator.pop(ctx);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Data CSV berhasil disalin! '
                      'Tempelkan langsung di Microsoft Excel / Sheets.',
                    ),
                    backgroundColor: Color(0xFF1E3A8A),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}