/*
Copyright (C) 2026  Milli Zardini

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/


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
