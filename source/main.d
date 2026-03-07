import std.stdio;
import std.concurrency;
import core.thread.osthread : Thread;
import core.time : dur;
import serial;

string help_msg = "Utility for configuring MeshCore repeaters through the USB serial interface";

int s_port;

IORESULT sendcmd(string cmd) {
    cmd ~= '\r';
    return serial_write(s_port, cmd);
}

string get_response() {
    return serial_read(s_port);
}

void main()
{
	writeln(help_msg);

	s_port = serial_init("/dev/ttyACM2");
	Thread.sleep(dur!("msecs")(500));
    scope(exit) serial_close(s_port);

	int res = sendcmd("clock");
	if( res == IORESULT.FAILWRITE ) {
    	writeln("failed to write to serial");
    	return;
	}

	string answer = get_response();
	writeln(answer);

}
