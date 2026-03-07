import std.stdio;
import std.concurrency;
import core.thread.osthread : Thread;
import core.time : dur;
import serial;

string help_msg = "Utility for configuring MeshCore repeaters through the USB serial interface";

void main()
{
	writeln(help_msg);

	int s = serial_init("/dev/ttyACM1");
	Thread.sleep(dur!("msecs")(500));

	serial_write(s, "advert");

	//string answer = serial_read(s);
	//writeln(answer);

	serial_close(s);
}
