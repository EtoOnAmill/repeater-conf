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



import std.stdio;
import std.string;
import std.algorithm;
import std.concurrency;
import core.time;
import core.thread.osthread;
version (Posix) {
    import posix_serial;
}

auto serial_init = &init;
auto serial_read = &s_read;
auto serial_write = &s_write;
auto serial_close = &s_close;
alias IORESULT = IORES;

enum OK = 0;
enum Action {
    NOTHING,
    CLOSE,
    STOP,
    OPEN,
}

int s_port;


IORESULT sendcmd(string cmd) {
    cmd ~= '\r';
    return serial_write(s_port, cmd);
}

string get_response() {
    return serial_read(s_port);
}

static void repl(string serial_path) {
	s_port = serial_init(serial_path);
	scope(exit) serial_close(s_port);
    if( s_port == -1 ) {
        writeln("Unable to open ", serial_path);
    }

loop: 
    while(1) {
        Action todo = Action.NOTHING;
        receive(
            (string cmd) {
                if( s_port == -1 ) {
                	writeln("No serial connection present");
                    return;
                }
                int res = sendcmd(cmd);
            	if( res == IORESULT.FAILWRITE ) {
                	writeln("Failed to write to serial");
                	ownerTid.send(res);
            	}
            	string response = get_response();
            	skipOver(response, cmd);
                writeln( response.strip() );
            },
            (Action a) {
                todo = a;
            }
        );
        final switch(todo) {
            case Action.STOP:
                serial_close(s_port);
                break loop;
            case Action.CLOSE:
                serial_close(s_port);
                s_port = -1;
                break;
            case Action.OPEN:
                if( s_port == -1 ) {
                    serial_path = receiveOnly!string;
                	s_port = serial_init(serial_path);
                    if( s_port == -1 ) {
                        writeln("Unable to open ", serial_path);
                    }
                } else {
                    // TODO allow multiple concurrent connections
                    cast(void) receiveOnly!string;
                    writeln("Already bound to ", serial_path, "; Close the connection before opening another one");
                }
                break;
            case Action.NOTHING:
                break;
                }
        todo = Action.NOTHING;

        Thread.sleep( dur!("msecs")(10) );
    }

    return;
}
