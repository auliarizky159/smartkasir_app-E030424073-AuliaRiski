
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;
  late Future<List<Map<String, dynamic>>> _topProdukFuture;

  @override
  void initState() {
    super.initState();
    _muatDataRiwayat();
  }

  // Memuat seluruh data riwayat penjualan.
  void _muatDataRiwayat() {
    _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
    _omzetFuture =
        DatabaseHelper.instance.getRingkasanOmzetHariIni();
    _topProdukFuture =
        DatabaseHelper.instance.getTopProdukTerlaris(limit: 5);

    if (mounted) {
      setState(() {});
    }
  }

  // Format tanggal transaksi.
  String _formatTanggal(String isoString) {
    try {
      final tanggal = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy, HH:mm').format(tanggal);
    } catch (_) {
      return isoString;
    }
  }

  // Format angka menjadi Rupiah.
  String _formatRupiah(dynamic nominal) {
    final nilai = nominal is num ? nominal : 0;
    return _currency.format(nilai);
  }

  // Menampilkan pesan.
  void _tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Menampilkan detail transaksi.
  Future<void> _tampilkanDetailTransaksi(Transaksi trx) async {
    if (trx.id == null) {
      _tampilkanPesan('ID transaksi tidak ditemukan.');
      return;
    }

    try {
      final details =
          await DatabaseHelper.instance.getDetailTransaksi(trx.id!);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) {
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
                      'Tidak ada rincian produk.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    )
                  else
                    ...details.map(
                      (d) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d.namaProduk,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${_formatRupiah(d.hargaSatuan)} x ${d.jumlahQty}',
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
                              _formatRupiah(d.subtotal),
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

                  _barisDetail(
                    'Total Tagihan:',
                    _formatRupiah(trx.totalBelanja),
                    tebal: true,
                    warna: const Color(0xFF1E3A8A),
                  ),
                  _barisDetail(
                    'Nominal Bayar:',
                    _formatRupiah(trx.nominalBayar),
                  ),
                  _barisDetail(
                    'Kembalian:',
                    _formatRupiah(trx.nominalKembali),
                    warna: Colors.green.shade700,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.print_outlined, size: 16),
                label: const Text('Struk Thermal 58mm'),
                onPressed: () {
                  Navigator.pop(ctx);

                  ThermalReceiptHelper.showThermalPreviewDialog(
                    context,
                    transaksi: trx,
                    details: details,
                  );
                },
              ),
            ],
          );
        },
      );
    } catch (e) {
      _tampilkanPesan('Gagal memuat detail transaksi: $e');
    }
  }

  // Widget baris informasi pembayaran.
  Widget _barisDetail(
    String judul,
    String nilai, {
    bool tebal = false,
    Color? warna,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            judul,
            style: TextStyle(
              fontSize: 12,
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: tebal ? 14 : 12,
                fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Banner ringkasan omzet.
  Widget _buildRingkasanOmzet() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _omzetFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Gagal memuat ringkasan omzet: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final data = snapshot.data ?? {};
        final omzet = data['total_omzet'] ?? 0;
        final totalTrx = data['total_transaksi'] ?? 0;
        final totalItem = data['total_item_terjual'] ?? 0;

        return Card(
          elevation: 2,
          color: const Color(0xFF1E3A8A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        DateFormat('dd MMM yyyy').format(DateTime.now()),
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
                  _formatRupiah(omzet),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(color: Colors.white24, height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Transaksi',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '$totalTrx Faktur',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Produk Terjual',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '$totalItem Pcs',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Analitik produk terlaris.
  Widget _buildTopProduk() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _topProdukFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Gagal memuat analitik: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final topList = snapshot.data ?? [];

        if (topList.isEmpty) {
          return Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Belum ada data analitik produk terjual.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
          );
        }

        return Card(
          elevation: 1,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: List.generate(topList.length, (i) {
                final row = topList[i];
                final nama = row['nama_produk']?.toString() ?? 'Produk';
                final totalQty =
                    (row['total_qty'] as num?)?.toInt() ?? 0;
                final totalOmzet =
                    (row['total_omzet'] as num?)?.toDouble() ?? 0.0;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: i == 0
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFF1E3A8A)
                                .withValues(alpha: 0.1),
                        child: Text(
                          '#${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: i == 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Terjual: $totalQty Pcs',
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
                        _formatRupiah(totalOmzet),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  // Daftar faktur transaksi.
  Widget _buildDaftarTransaksi() {
    return FutureBuilder<List<Transaksi>>(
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
          return Center(
            child: Text('Terjadi kesalahan: ${snapshot.error}'),
          );
        }

        final daftar = snapshot.data ?? [];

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
                    style: TextStyle(color: Colors.grey.shade600),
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
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final trx = daftar[index];

            return Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                onTap: () => _tampilkanDetailTransaksi(trx),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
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
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trx.nomorFaktur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: trx.metodePembayaran == 'TUNAI'
                              ? Colors.green.shade50
                              : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          trx.metodePembayaran,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: trx.metodePembayaran == 'TUNAI'
                                ? Colors.green.shade800
                                : Colors.blue.shade800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 5),
                    Text(
                      '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      'Kasir: ${trx.namaKaryawan ?? "Ahmad"}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      'Member: ${trx.namaPelanggan ?? "Umum"}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
                trailing: SizedBox(
                  width: 105,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          _formatRupiah(trx.totalBelanja),
                          textAlign: TextAlign.end,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A8A),
                            fontSize: 12,
                          ),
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
              ),
            );
          },
        );
      },
    );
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
            icon: const Icon(Icons.table_view),
            tooltip: 'Ekspor Rekap CSV',
            onPressed: () async {
            try {
            final listTrx = await _transaksiFuture;

          if (!context.mounted) return;

          await ThermalReceiptHelper.showCsvExportDialog(
            context,
            listTransaksi: listTrx,
            );
         } catch (e) {
         if (!context.mounted) return;

           _tampilkanPesan(
           'Gagal mengambil data transaksi: $e',
              );
            }
          },
          ),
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

    try {
      await Future.wait([
        _transaksiFuture,
        _omzetFuture,
        _topProdukFuture,
      ]);
    } catch (_) {
      // Error ditampilkan melalui FutureBuilder.
    }
  },
  child: SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRingkasanOmzet(),

              const SizedBox(height: 20),

              const Row(
                children: [
                  Icon(
                    Icons.trending_up,
                    color: Color(0xFF1E3A8A),
                    size: 20,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Analitik Top Produk Terlaris',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              _buildTopProduk(),

              const SizedBox(height: 20),

              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),

              const SizedBox(height: 10),

              _buildDaftarTransaksi(),
            ],
          ),
        ),
      ),
    );
  }
}
