import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../core/soundfont_upload.dart';
import '../../../data/admin_repository.dart';
import '../../../models/piano_soundfont_models.dart';

class PianoSoundfontPanel extends StatefulWidget {
  const PianoSoundfontPanel({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<PianoSoundfontPanel> createState() => _PianoSoundfontPanelState();
}

class _PianoSoundfontPanelState extends State<PianoSoundfontPanel> {
  static const _maxSizeBytes = 500 * 1024 * 1024;

  List<PianoSoundfontRelease> releases = const [];
  bool loading = true;
  bool uploading = false;
  bool validating = false;
  double uploadProgress = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final values = await widget.repository.loadPianoSoundfonts();
      if (mounted) setState(() => releases = values);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _upload() async {
    if (uploading || !widget.repository.isSuperAdmin) return;
    final source = await BrowserSoundfontUploader.pick();
    if (source == null || !mounted) return;
    if (!source.name.toLowerCase().endsWith('.sf2')) {
      _showError('只能上传 .sf2 文件');
      return;
    }
    if (source.sizeBytes <= 0 || source.sizeBytes > _maxSizeBytes) {
      _showError('文件大小必须在 1 B 到 500 MB 之间');
      return;
    }
    setState(() {
      uploading = true;
      validating = false;
      uploadProgress = 0;
      error = null;
    });
    PianoSoundfontUploadTicket? ticket;
    var directUploadCompleted = false;
    try {
      ticket = await widget.repository.preparePianoSoundfontUpload(
        filename: source.name,
        contentType: source.contentType,
        sizeBytes: source.sizeBytes,
      );
      await BrowserSoundfontUploader.upload(
        source: source,
        ticket: ticket,
        onProgress: (sent, total) {
          if (!mounted) return;
          setState(() {
            uploadProgress = total <= 0 ? 0 : (sent / total).clamp(0, 1);
          });
        },
      );
      directUploadCompleted = true;
      final completed = await widget.repository.completePianoSoundfontUpload(
        ticket.id,
      );
      if (!mounted) return;
      setState(() {
        validating = completed.isProcessing;
        releases = widget.repository.pianoSoundfonts;
      });
      final terminal = await _pollValidation(ticket.id);
      if (!mounted) return;
      if (terminal?.status == 'READY') {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('音色校验完成，可以发布')));
      } else if (terminal?.status == 'FAILED' ||
          terminal?.status == 'EXPIRED') {
        throw ApiException(terminal?.failureReason ?? '音色校验失败');
      }
    } catch (value) {
      final failedTicket = ticket;
      if (failedTicket != null && !directUploadCompleted) {
        await _reportUploadFailure(failedTicket, value);
      }
      if (mounted) {
        final message = value is BrowserSoundfontUploadException
            ? value.message
            : readableError(value);
        setState(() => error = message);
        _showError(message);
      }
    } finally {
      if (mounted) {
        setState(() {
          uploading = false;
          validating = false;
        });
      }
    }
  }

  Future<void> _reportUploadFailure(
    PianoSoundfontUploadTicket ticket,
    Object error,
  ) async {
    final reason = error is BrowserSoundfontUploadException
        ? error.reason
        : 'DIRECT_UPLOAD_FAILED';
    try {
      await widget.repository.failPianoSoundfontUpload(
        id: ticket.id,
        reason: reason,
      );
    } catch (_) {
      try {
        await widget.repository.loadPianoSoundfonts();
      } catch (_) {
        return;
      }
    }
    if (mounted) {
      setState(() => releases = widget.repository.pianoSoundfonts);
    }
  }

  Future<PianoSoundfontRelease?> _pollValidation(int id) async {
    for (var attempt = 0; attempt < 150; attempt++) {
      final values = await widget.repository.loadPianoSoundfonts();
      final target = values.where((item) => item.id == id).firstOrNull;
      if (!mounted) return null;
      setState(() => releases = values);
      if (target == null || !target.isProcessing) return target;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    throw const ApiException('服务端仍在校验，可稍后刷新查看');
  }

  Future<void> _publish(PianoSoundfontRelease release) async {
    if (!widget.repository.isSuperAdmin) return;
    final reason = await _reasonDialog(release);
    if (reason == null || !mounted) return;
    setState(() => loading = true);
    try {
      await widget.repository.publishPianoSoundfont(release, reason: reason);
      if (!mounted) return;
      setState(() => releases = widget.repository.pianoSoundfonts);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            release.status == 'ARCHIVED' ? '历史版本已回滚并发布' : '钢琴音色已发布',
          ),
        ),
      );
    } catch (value) {
      if (mounted) _showError(readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<String?> _reasonDialog(PianoSoundfontRelease release) async {
    final controller = TextEditingController(
      text: release.status == 'ARCHIVED' ? '回滚钢琴音色历史版本' : '发布新的钢琴音色',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(release.status == 'ARCHIVED' ? '确认回滚' : '确认发布'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: '操作原因'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
            },
            child: Text(release.status == 'ARCHIVED' ? '确认回滚' : '确认发布'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final published = releases.where((item) => item.isPublished).firstOrNull;
    return Column(
      children: [
        ShellCard(
          title: '上传新音色',
          trailing: FilledButton.icon(
            onPressed: uploading || !widget.repository.isSuperAdmin
                ? null
                : _upload,
            icon: const Icon(Icons.upload_file),
            label: Text(uploading ? '上传中' : '选择 .sf2 文件'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                published == null
                    ? '当前没有已发布版本'
                    : '当前发布：${published.filename}（${_size(published.sizeBytes)}）',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (uploading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: validating ? null : uploadProgress,
                ),
                const SizedBox(height: 8),
                Text(
                  validating
                      ? '上传完成，服务端正在校验文件结构与 SHA-256…'
                      : '正在直传私有 OSS ${(uploadProgress * 100).floor()}%',
                ),
              ],
              if (!widget.repository.isSuperAdmin) ...[
                const SizedBox(height: 10),
                const Text('仅超级管理员可以上传和发布音色。'),
              ],
            ],
          ),
        ),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '版本历史（${releases.length}）',
          trailing: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  tooltip: '刷新',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: releases.isEmpty && !loading
              ? const EmptyState(label: '还没有钢琴音色版本')
              : AdminDataTable(
                  minWidth: 1040,
                  columns: const [
                    'ID',
                    '文件名',
                    '大小',
                    'SHA-256',
                    '状态',
                    '校验时间',
                    '发布时间',
                    '失败原因',
                    '操作',
                  ],
                  rows: [
                    for (final release in releases)
                      DataRow(
                        cells: [
                          DataCell(Text('${release.id}')),
                          DataCell(Text(release.filename)),
                          DataCell(Text(_size(release.sizeBytes))),
                          DataCell(
                            Tooltip(
                              message: release.sha256 ?? '-',
                              child: Text(_shortHash(release.sha256)),
                            ),
                          ),
                          DataCell(StatusTag(_status(release.status))),
                          DataCell(Text(_time(release.verifiedAt))),
                          DataCell(Text(_time(release.publishedAt))),
                          DataCell(
                            Tooltip(
                              message: _failureReason(release.failureReason),
                              child: SizedBox(
                                width: 150,
                                child: Text(
                                  _failureReason(release.failureReason),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            release.canPublish
                                ? TextButton(
                                    onPressed:
                                        loading ||
                                            !widget.repository.isSuperAdmin
                                        ? null
                                        : () => _publish(release),
                                    child: Text(
                                      release.status == 'ARCHIVED'
                                          ? '回滚'
                                          : '发布',
                                    ),
                                  )
                                : const Text('-'),
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  String _size(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb >= 10 ? mb.toStringAsFixed(0) : mb.toStringAsFixed(1)} MB';
  }

  String _shortHash(String? value) {
    if (value == null || value.isEmpty) return '-';
    return value.length <= 16 ? value : '${value.substring(0, 16)}…';
  }

  String _time(DateTime? value) {
    if (value == null) return '-';
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  String _status(String value) => switch (value) {
    'UPLOADING' => '等待上传完成',
    'VALIDATION_PENDING' => '等待校验',
    'VALIDATING' => '校验中',
    'READY' => '可发布',
    'PUBLISHED' => '已发布',
    'ARCHIVED' => '已归档',
    'FAILED' => '失败',
    'EXPIRED' => '已过期',
    _ => value,
  };

  String _failureReason(String? value) => switch (value) {
    null || '' => '-',
    'DIRECT_UPLOAD_NETWORK_ERROR' => '浏览器连接 OSS 失败',
    'DIRECT_UPLOAD_HTTP_ERROR' => 'OSS 拒绝上传',
    'DIRECT_UPLOAD_ABORTED' => '浏览器已取消上传',
    'DIRECT_UPLOAD_FAILED' => '浏览器直传失败',
    'UPLOAD_NOT_COMPLETED_BEFORE_EXPIRY' => '上传未在有效期内完成',
    'UPLOAD_URL_EXPIRED' => '上传链接已过期',
    'UPLOAD_SIZE_MISMATCH' => '上传文件大小不一致',
    _ => value,
  };
}
