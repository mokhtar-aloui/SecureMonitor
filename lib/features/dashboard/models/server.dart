
class Server {
  final String name;
  final String address;
  final String status;
  final double cpu;
  final double ram;

  const Server({
    required this.name,
    required this.address,
    required this.status,
    required this.cpu,
    required this.ram,
  });

  Server copyWith({
    String? status,
    double? cpu,
    double? ram,
  }) {
    return Server(
      name: name,
      address: address,
      status: status ?? this.status,
      cpu: cpu ?? this.cpu,
      ram: ram ?? this.ram,
    );
  }
}
