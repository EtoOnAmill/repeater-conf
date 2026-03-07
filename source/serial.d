version (Posix) {
    import posix_serial;
}

auto serial_init = &init;
auto serial_read = &s_read;
auto serial_write = &s_write;
auto serial_close = &s_close;
alias IORESULT = IORES;
