import 'package:material_ui/material_ui.dart';
import 'package:repsystem/image_service.dart';
import 'package:repsystem/theme.dart';

class PhotoStepForm extends StatefulWidget {
  final List<String> initialImages;
  final Function(List<String>) onNext;
  final VoidCallback onBack;

  const PhotoStepForm({
    super.key,
    required this.initialImages,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<PhotoStepForm> createState() => _PhotoStepFormState();
}

class _PhotoStepFormState extends State<PhotoStepForm> {
  late List<String> _images;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _images = List.from(widget.initialImages);
  }

  Future<void> _pickPhoto() async {
    setState(() => _isUploading = true);
    try {
      final url = await ImageService.pickAndUploadImage();
      if (url != null) {
        setState(() => _images.add(url));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Device Evidence & Photos",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
                "Upload photos of the device condition, scratches, or specific damage.",
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 32),
            Expanded(
              child: _images.isEmpty && !_isUploading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_search,
                              size: 64, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text("No photos added yet",
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: _images.length + (_isUploading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _images.length && _isUploading) {
                          return Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.borderGrey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Center(
                                child: CircularProgressIndicator()),
                          );
                        }
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _images[index],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: IconButton(
                                  icon: const Icon(Icons.close,
                                      size: 10, color: Colors.white),
                                  onPressed: () =>
                                      setState(() => _images.removeAt(index)),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text("BACK")),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: _isUploading ? null : _pickPhoto,
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text("ADD PHOTO"),
                ),
                const SizedBox(width: 12),
                FilledButton(
                    onPressed: () => widget.onNext(_images),
                    child: const Text("CONTINUE")),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
