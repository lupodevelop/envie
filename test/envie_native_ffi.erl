-module(envie_native_ffi).
-export([native_get/1, native_set/2, leading_combining_mark_crashes/0, supplementary_chars_rejected/0, nfc/1]).

%% Reads and writes the environment the way any other Erlang code does,
%% so envie can be checked against what the OS actually holds.
native_get(Name) ->
    case os:getenv(unicode:characters_to_list(Name)) of
        false -> {error, nil};
        Value -> {ok, unicode:characters_to_binary(Value)}
    end.

native_set(Name, Value) ->
    os:putenv(unicode:characters_to_list(Name), unicode:characters_to_list(Value)),
    nil.

%% On macOS, OTP 29 aborts the VM when os:getenv reads a value that starts
%% with a combining mark (size_object: bad tag). Linux is not affected.
leading_combining_mark_crashes() ->
    os:type() =:= {unix, darwin}.

%% On Windows, os:putenv raises badarg for characters above U+FFFF.
supplementary_chars_rejected() ->
    os:type() =:= {win32, nt}.

nfc(Value) ->
    unicode:characters_to_nfc_binary(Value).
