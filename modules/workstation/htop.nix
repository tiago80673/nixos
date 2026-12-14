{
	config,
	...
}:{
	# htoprc becomes a read-only store symlink: changes made in the UI (F2)
	# no longer persist, edit them here instead.
	programs.htop = {
		enable = true;
		settings = with config.lib.htop; {
			# Threads share their process's memory, so listing them repeats the
			# same MEM% once per thread (e.g. dozens of identical firefox lines)
			hide_userland_threads = true;
			hide_kernel_threads = true;
			# Tree view only sorts among siblings; flat list sorts globally
			tree_view = false;
			# PSS splits shared pages between the processes using them, so
			# multi-process apps don't double count like RES / MEM% do.
			# Other users' processes (root) show no PSS without privileges.
			fields = with fields; [
				PID
				USER
				PRIORITY
				NICE
				M_VIRT
				M_RESIDENT
				M_PSS
				STATE
				PERCENT_CPU
				PERCENT_MEM
				TIME
				COMM
			];
			sort_key = fields.M_PSS;
			sort_direction = -1;
			show_program_path = false;
			highlight_megabytes = true;
			highlight_threads = true;
			show_cached_memory = true;
			enable_mouse = true;
			header_layout = "two_50_50";
			column_meters_0 = "LeftCPUs2 Memory Swap";
			column_meter_modes_0 = [ 1 1 1 ];
			column_meters_1 = "RightCPUs2 Tasks LoadAverage Uptime";
			column_meter_modes_1 = [ 1 2 2 2 ];
		};
	};
}
