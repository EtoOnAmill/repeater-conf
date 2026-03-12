import std.string;
import core.sys.posix.fcntl;
import core.sys.posix.termios;
import core.sys.posix.unistd;

const string[] serial_paths = [ "/dev/serial/by-id/", "/sys/class/tty/" ];

const int baudrate = 115200;
enum IORES {
    SUCCESS,
    FAILWRITE
}

int init(string path) {
    int serial = open(path.toStringz, O_RDWR);
    if( serial == -1 ) return serial;

    termios mode = {
        c_cflag: CS8 | CREAD | CLOCAL,
    };
    mode.c_cc[VMIN]=0;
	mode.c_cc[VTIME]=5;
    cfsetispeed(&mode, B38400);
    cfsetospeed(&mode, B38400);

    tcsetattr(serial, TCSAFLUSH, &mode);

    //write(serial, "\r".ptr, "\r".length);
    return serial;
}



IORES s_write(int serial, string msg) {
    long res = write(serial, msg.ptr, msg.length);

    if( res != msg.length ) {
        return IORES.FAILWRITE;
    }

    tcdrain(serial);
    return IORES.SUCCESS;
}



string s_read(int serial) {
    string answer = "";
    int limit = 0;
	char c = '>';
	while( true && limit < 4096 )
	{
		if( read(serial, &c, c.sizeof) != 1 ) break;
		else { /*import std.stdio; writeln(c);*/ answer ~= c; }
		limit++;
	}

    return answer;
}

void s_close(int serial) {
    close(serial);
}
