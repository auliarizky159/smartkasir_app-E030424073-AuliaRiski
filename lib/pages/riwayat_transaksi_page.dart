// Layar Riwayat Penjualan & Rekapitulasi Omzet Kasir SmartKasir
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;

  @override
  void initState() {
    super.initState();

    // Jangan panggil setState saat inisialisasi pertama.
    _muatFutureRiwayat();
  }

  void _muatFutureRiwayat() {
    _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
    _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
  }

  // Dipakai tombol refresh dan pull-to-refresh.
  void _muatDataRiwayat() {
    setState(_muatFutureRiwayat);
  }

  Future<void> _tampilkanDetailTransaksi(Transaksi trx) async {
    final idTransaksi = trx.id;

    if (idTransaksi == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID transaksi tidak ditemukan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final details =
          await DatabaseHelper.instance.getDetailTransaksi(idTransaksi);

      if (!mounted) return;

      showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: Color(0xFF1E3A8A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trx.nomorFaktur,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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
                    'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'Pelanggan: ${trx.namaPelanggan ?? "Pelanggan Umum"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'Metode: ${trx.metodePembayaran}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  const Text(
                    'Rincian Belanja:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (details.isEmpty)
                    const Text(
                      'Rincian barang tidak ditemukan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    )
                  else
                    ...details.map(
                      (detail) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    detail.namaProduk,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${_currency.format(detail.hargaSatuan)} x ${detail.jumlahQty}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _currency.format(detail.subtotal),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 20),
                  _barisRingkasan(
                    'Total Tagihan:',
                    _currency.format(trx.totalBelanja),
                    tebal: true,
                    warna: const Color(0xFF1E3A8A),
                    ukuran: 15,
                  ),
                  _barisRingkasan(
                    'Nominal Bayar:',
                    _currency.format(trx.nominalBayar),
                  ),
                  _barisRingkasan(
                    'Kembalian:',
                    _currency.format(trx.nominalKembali),
                    tebal: true,
                    warna: Colors.green.shade700,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat detail transaksi: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _barisRingkasan(
    String label,
    String nilai, {
    bool tebal = false,
    Color? warna,
    double ukuran = 12,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            nilai,
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTanggalIndonesia(DateTime tanggal, {bool panjang = false}) {
    const namaBulanSingkat = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    const namaBulanPanjang = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];

    final bulan = panjang
        ? namaBulanPanjang[tanggal.month - 1]
        : namaBulanSingkat[tanggal.month - 1];
    final tanggalTeks =
        '${tanggal.day.toString().padLeft(2, '0')} $bulan ${tanggal.year}';

    if (panjang) return tanggalTeks;

    final jam = tanggal.hour.toString().padLeft(2, '0');
    final menit = tanggal.minute.toString().padLeft(2, '0');
    return '$tanggalTeks, $jam:$menit';
  }

  String _formatTanggal(String isoString) {
    try {
      final tanggal = DateTime.parse(isoString).toLocal();
      return _formatTanggalIndonesia(tanggal);
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Riwayat Penjualan & Laporan'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Laporan',
            onPressed: _muatDataRiwayat,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _muatDataRiwayat();
          await Future.wait([
            _transaksiFuture,
            _omzetFuture,
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Banner ringkasan omzet hari ini.
              FutureBuilder<Map<String, dynamic>>(
                future: _omzetFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _kartuError(
                      'Gagal memuat ringkasan omzet: ${snapshot.error}',
                    );
                  }

                  final data = snapshot.data ?? <String, dynamic>{};
                  final num omzet = data['total_omzet'] as num? ?? 0;
                  final totalTrx = data['total_transaksi'] ?? 0;
                  final totalItem = data['total_item_terjual'] ?? 0;

                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: const Color(0xFF1E3A8A),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Omzet Penjualan Hari Ini',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _formatTanggalIndonesia(DateTime.now(), panjang: true),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _currency.format(omzet),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(
                            color: Colors.white24,
                            height: 24,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _statistikOmzet(
                                  'Total Transaksi',
                                  '$totalTrx Faktur',
                                ),
                              ),
                              Expanded(
                                child: _statistikOmzet(
                                  'Produk Terjual',
                                  '$totalItem Pcs',
                                ),
                              ),
                            ],
                          ),
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 2. Judul daftar transaksi.
              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 10),

              // 3. Daftar kartu faktur dari SQLite.
              FutureBuilder<List<Transaksi>>(
                future: _transaksiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return _kartuError(
                      'Terjadi kesalahan: ${snapshot.error}',
                    );
                  }

                  final daftar = snapshot.data ?? <Transaksi>[];

                  if (daftar.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada transaksi tercatat',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final trx = daftar[index];
                      final isTunai =
                          trx.metodePembayaran.toUpperCase() == 'TUNAI';

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        color: Colors.white,
                        child: ListTile(
                          onTap: () => _tampilkanDetailTransaksi(trx),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor:
                                const Color(0xFF1E3A8A).withValues(alpha: 0.1),
                            child: const Icon(
                              Icons.point_of_sale,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  trx.nomorFaktur,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isTunai
                                      ? Colors.green.shade50
                                      : Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  trx.metodePembayaran,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isTunai
                                        ? Colors.green.shade800
                                        : Colors.blue.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Kasir: ${trx.namaKaryawan ?? "Kasir"} | Member: ${trx.namaPelanggan ?? "Umum"}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _currency.format(trx.totalBelanja),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E3A8A),
                                  fontSize: 13,
                                ),
                              ),
                              const Text(
                                'Lihat Detail >',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statistikOmzet(String judul, String nilai) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        Text(
          nilai,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _kartuError(String pesan) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          pesan,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}
