/*
repeater-conf, frontend for MeshCore repeaters serial interface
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
import std.algorithm;
import std.getopt;
import std.concurrency;
import std.regex;
import std.string : strip;
import core.thread.osthread : Thread;
import core.time : dur;
import serial;

string help_msg = "Utility for configuring MeshCore repeaters through the USB serial interface";

enum CMD {
    REBOOT,
    CLKREBOOT, // reset clock and reboot
    CLOCK_SYNC,
    CLOCK,
    TIME, // <epoch_sec>; set the time to the unix epoch
    ADVERT,
    START_OTA, // start OTA firmware update
    ERASE, // factory reset
    NEIGHBORS,
    NEIGHBORS_REMOVE, // <pubkey_prefix>; remove neighbour
    CLEAR_STATS,
    STATS_CORE,
    STATS_RADIO,
    STATS_PACKETS,
    LOG_START,
    LOG_STOP,
    LOG_ERASE,
    LOG,
    VER, // get version
    BOARD, // get hardware name
    GET_RADIO,
    SET_RADIO, // <freq>,<bw>,<sf>,<cr>
    GET_TX,
    SET_TX, // <dbm>
    TEMPRADIO, // <freq>,<bw>,<sf>,<cr>,<timout_min>; change radio for mins
    GET_FREQ,
    SET_FREQ, // <freq>
    GET_NAME,
    SET_NAME, // <name>
    GET_LAT,
    SET_LAT, // <deg>
    GET_LON,
    SET_LON, // <deg>
    GET_PRV_KEY,
    SET_PRV_KEY, // <privkey>
    PASSWORD, // <new_pass>; set new password
    GET_GUEST_PASSWORD,
    SET_GUEST_PASSWORD, // <pass>
    GET_OWNER_INFO,
    SET_OWNER_INFO, // <text>; // '|' are treated as newlines in the text
    GET_ADC_MULTIPLIER,
    SET_ADC_MULTIPLIER, // <val>; 0.0 < val < 10.0
    POWERSAVING, // <state>?; state=on|off
    GET_REPEAT,
    SET_REPEAT, // <state>; state=on|off
    GET_TXDELAY,
    SET_TXDELAY, // <val>; 0 < value < 2
    GET_DIRECT_TXDELAY,
    SET_DIRECT_TXDELAY, // <val>; 0 < value < 2
    GET_RXDELAY,
    SET_RXDELAY, // <val>; 0 < value < 2
    GET_AF,
    SET_AF, // <val>; 0 < value < 9
    GET_INT_THRESH,
    SET_INT_THRESH, // <val>
    GET_AGC_RESET_INTERVAL,
    SET_AGC_RESET_INTERVAL, // <val>; val rounded to multiple of four
    GET_MULTI_ACKS,
    SET_MULTI_ACKS, // <state>; state=0|1
    GET_FLOOD_ADVERT_INTERVAL,
    SET_FLOOD_ADVERT_INTERVAL, // <hours>; 3 < hours < 168
    GET_ADVERT_INTERVAL,
    SET_ADVERT_INTERVAL, // <minutes>; 60 < hours < 240
    SETPERM, // <pubkey> <permissions>; permissions: 0=Guest,1=RO,2=RW,3=Admin. when missing the entry is removed
    GET_ACL,
    GET_ALLOW_READ_ONLY,
    SET_ALLOW_READ_ONLY, // <state>; state=on|off
    REGION_LOAD, // [<name> [flood_flag]]; '*' wildcard region, flood_flag=F for flooding
    REGION_SAVE,
    REGION_ALLOWF, // <name>
    REGION_DENYF, // <name>
    REGION_GET, // <name>
    REGION_HOME, // [<name>]
    REGION_PUT, // <name> [<parent_name>]
    REGION_REMOVE, // <name>
    REGION_LIST, // <filter>; filter=allowed|denied
    REGION,
    GPS, // [<state>]; state=on|off
    GPS_SYNC,
    GPS_SETLOC,
    GPS_ADVERT, // [<policy>]; policy=none|share|prefs
    SENSOR_LIST, // [<start>]
    SENSOR_GET, // <key>
    SENSOR_SET, // <key> <value>
    GET_BRIDGE_ENABLED,
    SET_BRIDGE_ENABLED, // <state>; state=on|off
    SET_BRIDGE_DELAY, // [<ms>]; 0 < ms < 10000
    GET_BRIDGE_SOURCE,
    SET_BRIDGE_SOURCE, // <source>; source=rx|tx
    GET_BRIDGE_BAUD,
    SET_BRIDGE_BAUD, // <rate>; rate=9600|19200|38400|57600|115200
    GET_BRIDGE_CHANNEL,
    SET_BRIDGE_CHANNEL, // <channel>; 1 < channel < 14
    GET_BRIDGE_SECRET,
    SET_BRIDGE_SECRET, // <secr>; secr: 16 char encryption key
}

int main(string[] args)
{
    string serial_path = null;

    try{
        auto opt = getopt(args,
            "p", &serial_path);
    	if( opt.helpWanted ) {
        	writeln(help_msg);
        	return !OK;
    	}
    } catch( Exception e ) {
    	writeln("Path required with option '-p'");
    	return !OK;
    }

    Tid serial_conn = spawn(&repl, serial_path);

loop:
    while(1) {
        string input = readln().strip();
        switch (input) {
            case "quit":
                serial_conn.send(Action.STOP);
                break loop;
            case "close":
                serial_conn.send(Action.CLOSE);
                break;
            default:
                if( input.skipOver("open ") ) {
                    serial_conn.send(Action.OPEN);
                    serial_conn.send(input);
                } else {
                    serial_conn.send(input);
                }
                break;
        }
    }

    return OK;
}
