import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/storage_service.dart';

/// NEW FEATURE: Response Team Chat Screen
/// Allows response team to chat with users in real-time
class ResponseChatScreen extends StatefulWidget {
  final String emergencyId;
  
  const ResponseChatScreen({
    super.key,
    required this.emergencyId,
  });

  @override
  State<ResponseChatScreen> createState() => _ResponseChatScreenState();
}

class _ResponseChatScreenState extends State<ResponseChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final StorageService _storageService = StorageService();
  
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  Timer? _chatPollingTimer;

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
    _startChatPolling();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _chatPollingTimer?.cancel();
    super.dispose();
  }

  /// NEW FEATURE: Poll for new messages from user
  void _startChatPolling() {
    _chatPollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _loadChatHistory();
    });
  }

  Future<void> _loadChatHistory() async {
    final emergency = await _storageService.getEmergencyById(widget.emergencyId);
    if (emergency != null) {
      final chatHistory = emergency['chatHistory'] as List<dynamic>? ?? [];
      if (mounted) {
        setState(() {
          _messages = chatHistory.map((msg) => Map<String, dynamic>.from(msg)).toList();
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    final responseTeamMessage = {
      'message': message.trim(),
      'isUser': false,
      'timestamp': DateTime.now().toIso8601String(),
      'senderId': 'response_team',
    };

    if (mounted) {
      setState(() {
        _messages.add(responseTeamMessage);
      });
      _messageController.clear();
      _scrollToBottom();
    }

    // Save to storage
    await _saveChatMessage(responseTeamMessage);
  }

  Future<void> _saveChatMessage(Map<String, dynamic> message) async {
    try {
      final emergency = await _storageService.getEmergencyById(widget.emergencyId);
      if (emergency != null) {
        final chatHistory = List<Map<String, dynamic>>.from(
          emergency['chatHistory'] as List<dynamic>? ?? []
        );
        chatHistory.add(message);
        
        await _storageService.saveEmergencyChat(
          emergencyId: widget.emergencyId,
          messages: chatHistory,
        );
      }
    } catch (e) {
      // Error saving chat
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat with User'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isUser = message['isUser'] as bool? ?? false;
                      
                      return Align(
                        alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isUser ? Colors.grey[200] : Colors.orange[700],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message['message'] as String? ?? '',
                                style: TextStyle(
                                  color: isUser ? Colors.black87 : Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(message['timestamp'] as String? ?? ''),
                                style: TextStyle(
                                  color: isUser 
                                      ? Colors.grey[600]
                                      : Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: _sendMessage,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () => _sendMessage(_messageController.text),
                        color: Colors.orange[700],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _formatTime(String timestamp) {
    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else {
        return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return '';
    }
  }
}

