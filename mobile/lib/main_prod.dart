import 'core/config/flavor.dart';
import 'bootstrap.dart';

void main() {
  FlavorConfig.configure(FlavorConfig.prod);
  bootstrap();
}
