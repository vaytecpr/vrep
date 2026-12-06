import os
import re
import shutil

BASE_DIR = r"c:\Users\vayte\OneDrive\Desktop\repsystem\flutter"
BACKUP_DIR = os.path.join(BASE_DIR, "backup_theme_refactor")

# Files to process (all directories)
ALL_FILES = [
    # Modals
    "lib/modals/client_form_modal.dart",
    "lib/modals/device_form_modal.dart",
    "lib/modals/form_usuario.dart",
    "lib/modals/edit_client.dart",
    "lib/modals/create_repair_modal.dart",
    "lib/modals/quick_edit_order.dart",
    "lib/modals/repair_details_modal.dart",
    "lib/modals/repair_update_modal.dart",
    "lib/modals/repair_workflow_stepper.dart",
    "lib/modals/create_workflow_modal.dart",
    "lib/modals/reservation.dart",
    "lib/modals/client_profile.dart",
    # Screens
    "lib/screens/clients_list_screen.dart",
    "lib/screens/login_screen.dart",
    "lib/screens/main_layout.dart",
    "lib/screens/repairs_menu_screen.dart",
    "lib/screens/admin_panel.dart",
    "lib/screens/settings_screen.dart",
    "lib/screens/staff_screen.dart",
    "lib/screens/profile_screen.dart",
    "lib/screens/reports_screen.dart",
    "lib/screens/reservation_screen.dart",
    "lib/screens/backup_screen.dart",
    "lib/screens/splash_screen.dart",
    # Menus
    "lib/menus/repair_menu.dart",
    "lib/menus/user_profile.dart",
    # Others
    "lib/neworderstepper/order_details.dart",
    "lib/reservations_list.dart",
    "lib/order_summary.dart",
    # NewOrderStepper
    "lib/neworderstepper/client_search.dart",
    "lib/neworderstepper/client_contactpref.dart",
    "lib/neworderstepper/device_details.dart",
    "lib/neworderstepper/service_conditions.dart",
    "lib/neworderstepper/photo_step.dart",
    "lib/neworderstepper/data_service.dart",
    "lib/neworderstepper/order_summary.dart",
    "lib/neworderstepper/new_order_stepper.dart",
    # Workflow steppers
    "lib/workflow_stepper/data_backup_step.dart",
    "lib/workflow_stepper/hardware_diagnostic_step.dart",
    "lib/workflow_stepper/microsoldering_step.dart",
    "lib/workflow_stepper/tune_up_step.dart",
    "lib/workflow_stepper/software_installation_step.dart",
    "lib/workflow_stepper/virus_removal_step.dart",
    "lib/workflow_stepper/hardware_installation_step.dart",
    "lib/workflow_stepper/os_preparation_step.dart",
    "lib/workflow_stepper/diagnosis_step.dart",
    "lib/workflow_stepper/final_report_step.dart",
    "lib/workflow_stepper/post_op_step.dart",
    "lib/workflow_stepper/quality_check_step.dart",
    "lib/workflow_stepper/service_detail_step.dart",
    "lib/workflow_stepper/service_selection_step.dart",
    "lib/workflow_stepper/signature_step.dart",
    "lib/workflow_stepper/work_done_step.dart",
]

def replace_in_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    original = content

    # Skip files that don't exist
    if not os.path.exists(filepath):
        print(f"  SKIP (not found): {filepath}")
        return False

    # Replacements
    replacements = {
        # Hardcoded colors first (more specific patterns)
        r'Color\(0xFFEF6C00\)': 'colorScheme.primary',
        r'Color\(0xFF1A73E8\)': 'colorScheme.primary',
        r'Color\(0xFF202124\)': 'colorScheme.onSurface',
        r'Color\(0xFF5F6368\)': 'colorScheme.onSurfaceVariant',
        r'Color\(0xFFDADCE0\)': 'theme.dividerColor',
        r'Color\(0xFFE0E0E0\)': 'theme.dividerColor',
        r'Color\(0xFFF8F9FA\)': 'colorScheme.surfaceContainerLowest',
        r'Color\(0xFFF1F3F4\)': 'colorScheme.surfaceContainerHighest',
        r'Color\(0xFF2E7D32\)': 'Colors.green.shade700',
        r'Color\(0xFFD32F2F\)': 'colorScheme.error',
        r'Color\(0xFF009688\)': 'colorScheme.primary',
        
        # AppColors replacements
        r'AppColors\.googleBlue': 'colorScheme.primary',
        r'AppColors\.textPrimary': 'colorScheme.onSurface',
        r'AppColors\.textSecondary': 'colorScheme.onSurfaceVariant',
        r'AppColors\.borderGrey': 'theme.dividerColor',
        r'AppColors\.surfaceGrey': 'colorScheme.surfaceContainerLowest',
        r'AppColors\.dividerGrey': 'theme.dividerColor',
        r'AppColors\.accentOrange': 'colorScheme.primary',
        r'AppColors\.successGreen': 'Colors.green.shade700',
        r'AppColors\.errorRed': 'colorScheme.error',
    }

    # Count AppColors usage before replacement
    appcolors_count = len(re.findall(r'AppColors\.\w+', content))
    
    for pattern, replacement in replacements.items():
        content = re.sub(pattern, replacement, content)

    if content == original:
        print(f"  NO CHANGES: {filepath}")
        return False

    # Remove theme import if no more AppColors references
    if appcolors_count > 0:
        remaining = len(re.findall(r'AppColors\.\w+', content))
        if remaining == 0:
            # Remove the import line
            content = re.sub(
                r"import 'package:repsystem/theme\.dart';\n",
                '',
                content
            )
            content = re.sub(
                r'import "package:repsystem/theme\.dart";\n',
                '',
                content
            )
            print(f"  REMOVED theme import from {filepath}")
    
    # Ensure theme/colorScheme variables exist in build methods
    # Only add if we made replacements and the variables aren't already there
    if 'colorScheme' in content and 'final colorScheme' not in content and 'colorScheme =' not in content:
        # Try to add after a build method start
        pass  # Manual check needed
    
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)
    
    print(f"  UPDATED: {filepath}")
    return True

def main():
    # Create backup
    os.makedirs(BACKUP_DIR, exist_ok=True)
    
    for rel_path in ALL_FILES:
        full_path = os.path.join(BASE_DIR, rel_path)
        if os.path.exists(full_path):
            # Backup
            backup_path = os.path.join(BACKUP_DIR, rel_path.replace('\\', '_').replace('/', '_'))
            shutil.copy2(full_path, backup_path)
            replace_in_file(full_path)
        else:
            print(f"  NOT FOUND: {full_path}")

if __name__ == "__main__":
    main()
