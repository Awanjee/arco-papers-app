import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input.dart';
import '../widgets/suggestion_chips.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    return Consumer<ChatProvider>(
      builder: (context, provider, _) {
        _scrollToBottom();
        return Column(
          children: [
            Expanded(
              child: provider.messages.isEmpty
                  ? _buildWelcome(context)
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s3,
                        horizontal: AppSpacing.s2,
                      ),
                      itemCount: provider.messages.length,
                      itemBuilder: (context, index) =>
                          ChatBubble(message: provider.messages[index]),
                    ),
            ),
            if (provider.messages.isEmpty) ...[
              SuggestionChips(
                onSuggestionTap: (text) => provider.sendMessage(text),
              ),
              const SizedBox(height: AppSpacing.s4),
            ],
            ChatInput(
              isLoading: provider.isLoading,
              onSend: (text) => provider.sendMessage(text),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWelcome(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColorsResolver.feature(context),
                borderRadius: AppRadius.rMd,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: AppColorsResolver.featureInk(context),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text.rich(
              TextSpan(
                text: 'Arco ',
                style: AppText.h2.copyWith(
                  color: AppColorsResolver.text1(context),
                ),
                children: [
                  TextSpan(
                    text: 'Papers',
                    style: AppText.h2.copyWith(
                      color: AppColorsResolver.link(context),
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s2),
            Text(
              'Ask about envelopes, paper, file carriers, bulk pricing, or place an order.',
              textAlign: TextAlign.center,
              style: AppText.bodyFor(
                context,
              ).copyWith(color: AppColorsResolver.text2(context)),
            ),
          ],
        ),
      ),
    );
  }
}
