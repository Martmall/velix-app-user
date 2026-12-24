library velix_core;

export 'config/environment.dart';
export 'config/supabase_config.dart';

export 'constants/app_colors.dart';
export 'constants/app_text_styles.dart';
export 'constants/car_images.dart';
export 'theme/app_theme.dart';
export 'localization/app_localization.dart';
export 'storage/secure_storage_service.dart';
export 'network/api_client.dart';
export 'network/upload_file.dart';

// Models
export 'models/user_model.dart';
export 'models/car_model.dart';
export 'models/booking_model.dart';
export 'models/payment_model.dart';
export 'models/notification_model.dart';
export 'models/chat_model.dart';
export 'models/support_ticket_model.dart';
export 'models/dispute_model.dart';
export 'models/pickup_model.dart';
export 'models/driver_task_model.dart';

// Services
export 'services/pricing_service.dart';
export 'services/realtime_service.dart';

// Data Sources & Repositories
export 'data_sources/remote/auth_remote_data_source.dart';
export 'data_sources/remote/vehicle_remote_data_source.dart';
export 'data_sources/remote/booking_remote_data_source.dart';
export 'data_sources/remote/payment_remote_data_source.dart';
export 'data_sources/remote/support_remote_data_source.dart';
export 'data_sources/remote/verification_remote_data_source.dart';
export 'data_sources/remote/pickup_remote_data_source.dart';
export 'data_sources/remote/driver_remote_data_source.dart';
export 'repositories/auth_repository.dart';
export 'repositories/vehicle_repository.dart';
export 'repositories/booking_repository.dart';
export 'repositories/fleet_repository.dart';
export 'repositories/payment_repository.dart';
export 'repositories/support_repository.dart';
export 'repositories/pickup_repository.dart';
export 'repositories/driver_repository.dart';

// Shared Components
export 'shared_components/buttons/primary_button.dart';
export 'shared_components/buttons/partner_orange_button.dart';
export 'shared_components/buttons/velix_back_button.dart';
export 'shared_components/headers/velix_app_header.dart';
export 'shared_components/feedback/velix_toast.dart';
export 'shared_components/display/velix_logo_header.dart';
export 'shared_components/inputs/app_text_field.dart';
export 'shared_components/inputs/otp_pin_input.dart';
export 'shared_components/inputs/country_code_picker.dart';
export 'shared_components/cards/car_card.dart';
export 'shared_components/navigation/app_bottom_nav_bar.dart';
export 'shared_components/states/loading_skeleton.dart';
export 'shared_components/states/empty_state_view.dart';
export 'services/biometric_auth_service.dart';
export 'shared_components/modals/social_auth_modal.dart';
export 'shared_components/modals/image_picker_modal.dart';
export 'shared_components/modals/auth_gate_modal.dart';
export 'shared_components/modals/legal_terms_modal.dart';
export 'shared_components/payments/flutterwave_checkout_screen.dart';
export 'shared_components/ticket/claim_ticket.dart';
export 'shared_components/time/countdown.dart';
export 'shared_components/pickup/pickup_widgets.dart';
export 'shared_components/handover/handover_screen.dart';
export 'shared_components/kit/velix_buttons.dart';
export 'shared_components/kit/velix_cars.dart';
export 'shared_components/kit/velix_fields.dart';
export 'shared_components/kit/velix_layout.dart';
export 'shared_components/kit/velix_navigation.dart';
export 'shared_components/kit/velix_notifications.dart';
export 'shared_components/kit/velix_states.dart';

