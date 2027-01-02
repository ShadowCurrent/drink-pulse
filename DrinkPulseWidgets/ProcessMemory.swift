import Darwin

enum ProcessMemory {
    /// The most memory that this process has used, as the system counts it against the limit of a widget.
    /// -1 when the system does not tell.
    static var peakMegabytes: Int64 {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? info.ledger_phys_footprint_peak / 1_048_576 : -1
    }
}
