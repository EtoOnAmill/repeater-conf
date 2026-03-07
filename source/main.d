import std.stdio;
import std.concurrency;
import core.thread.osthread : Thread;
import core.time : dur;
import serial;

string help_msg = "Utility for configuring MeshCore repeaters through the USB serial interface";

void main()
{
	writeln(help_msg);

	int s = serial_init("/dev/ttyACM2");
	Thread.sleep(dur!("msecs")(500));
    scope(exit) serial_close(s);

	int res = serial_write(s, "advert\r");
	if( res == IORESULT.FAILWRITE ) {
    	writeln("failed to write to serial");
    	return;
	}

	string answer = serial_read(s);
	writeln("answer: ", answer);

}
