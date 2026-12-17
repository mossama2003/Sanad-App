import 'dart:io';
import 'package:dotted_decoration/dotted_decoration.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_size.dart';
import '../../style/app_colors.dart';
import 'custom_icon.dart';

class CustomUploadFile extends StatelessWidget {
  const CustomUploadFile({
    super.key,
    this.image,
    this.networkImage,
    required this.onTap,
    required this.onRemove,
    this.icon,
    this.hint,
    this.title,
    this.titleSize,
    this.titleColor,
    this.height,
    this.isRequired = false,
    this.validator,
    this.minLines,
    this.maxLines,
    this.iconSize,
    this.iconColor,
    this.hintSize,
    this.hintColor,
  });

  final File? image;

  /// الصورة القديمة من API
  final String? networkImage;

  final VoidCallback onTap;
  final VoidCallback onRemove;

  final String? icon;
  final String? hint;
  final String? title;

  final double? titleSize;
  final Color? titleColor;

  final double? height;

  final bool isRequired;

  final String? Function(File?)? validator;

  final int? minLines;
  final int? maxLines;

  final double? iconSize;

  final Color? iconColor;

  final double? hintSize;

  final Color? hintColor;

  double get _containerHeight {
    if (height != null) return height!;

    if (minLines != null) {
      return AppSize.getHeight(60.0 * minLines!);
    }

    return AppSize.getHeight(60);
  }

  bool get hasImage => image != null || networkImage != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final textColor = theme.textTheme.bodyMedium?.color ?? AppColors.inputText;

    final borderColor = theme.dividerColor;

    final errorColor = theme.colorScheme.error;

    return FormField<File?>(
      initialValue: image,

      validator: (_) => validator?.call(image),

      builder: (field) {
        final hasError = field.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            if (title != null) ...[
              RichText(
                text: TextSpan(
                  text: title!,

                  style: TextStyle(
                    color: titleColor ?? AppColors.textSecondary,
                    fontSize: titleSize ?? AppSize.font(12),
                    fontWeight: FontWeight.w500,
                  ),

                  children: isRequired
                      ? [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: errorColor,
                              fontSize: titleSize ?? AppSize.font(12),
                            ),
                          ),
                        ]
                      : [],
                ),
              ),

              SizedBox(height: AppSize.getHeight(8)),
            ],

            Container(
              height: _containerHeight,

              width: double.infinity,

              decoration: DottedDecoration(
                shape: Shape.box,

                borderRadius: BorderRadius.circular(16),

                color: hasError ? errorColor : borderColor,

                strokeWidth: 1.5,

                dash: const [6, 4],
              ),

              child: !hasImage
                  ? InkWell(
                      onTap: () {
                        onTap();

                        field.didChange(image);
                      },

                      borderRadius: BorderRadius.circular(16),

                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,

                        children: [
                          CustomIcon(
                            icon: icon!,
                            width: AppSize.getSize(iconSize ?? 25),
                            height: AppSize.getSize(iconSize ?? 25),
                            color: iconColor ?? AppColors.iconGrey,
                          ),

                          SizedBox(height: AppSize.getHeight(8)),

                          Text(
                            hint!,

                            style: TextStyle(
                              color: hintColor ?? textColor,

                              fontSize: AppSize.font(hintSize ?? 14),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),

                          child: image != null
                              ? Image.file(
                                  image!,

                                  width: double.infinity,

                                  height: double.infinity,

                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  networkImage!,

                                  width: double.infinity,

                                  height: double.infinity,

                                  fit: BoxFit.cover,

                                  errorBuilder: (_, _, _) {
                                    return Center(
                                      child: CustomIcon(icon: AppIcons.info),
                                    );
                                  },
                                ),
                        ),

                        Positioned(
                          top: 8,

                          right: 8,

                          child: InkWell(
                            onTap: () {
                              onRemove();

                              field.didChange(null);
                            },

                            child: Container(
                              padding: AppSize.padding(all: 6),

                              decoration: const BoxDecoration(
                                color: Colors.black54,

                                shape: BoxShape.circle,
                              ),

                              child: CustomIcon(
                                icon: AppIcons.close,

                                color: AppColors.white,

                                width: AppSize.getSize(18),

                                height: AppSize.getSize(18),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            if (field.hasError)
              Padding(
                padding: EdgeInsets.only(
                  top: AppSize.getHeight(6),

                  left: AppSize.getWidth(4),
                ),

                child: Text(
                  field.errorText!,

                  style: TextStyle(
                    color: errorColor,

                    fontSize: AppSize.font(12),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
