-module(envie_ffi).
-export([get_env/1, set_env/2, unset_env/1, all_env/0, read_file/1, rescue/1]).

%% os:getenv/putenv work on lists of Unicode code points, while Gleam strings
%% are UTF-8 binaries, so every name and value goes through the unicode module.

get_env(Name) when is_binary(Name) ->
    case os:getenv(unicode:characters_to_list(Name)) of
        false -> {error, nil};
        Value -> {ok, unicode:characters_to_binary(Value)}
    end.

set_env(Name, Value) when is_binary(Name), is_binary(Value) ->
    os:putenv(unicode:characters_to_list(Name), unicode:characters_to_list(Value)),
    nil.

unset_env(Name) when is_binary(Name) ->
    os:unsetenv(unicode:characters_to_list(Name)),
    nil.

%% Entries starting with "=" are skipped: Windows keeps the current directory
%% of each drive in hidden entries such as "=C:=C:\", which are not variables.
all_env() ->
    maps:from_list([split_entry(Entry) || [C | _] = Entry <- os:getenv(), C =/= $=]).

%% Split NAME=VALUE at the first "=" code point. string:split works on
%% grapheme clusters and misses an "=" joined by a combining mark.
split_entry(Entry) ->
    {Key, Value} =
        case lists:splitwith(fun(C) -> C =/= $= end, Entry) of
            {K, [$= | V]} -> {K, V};
            {K, []} -> {K, []}
        end,
    {unicode:characters_to_binary(Key), unicode:characters_to_binary(Value)}.

%% Errors are envie:read_failure() values: not_found | {unreadable, Reason}.
read_file(Path) when is_binary(Path) ->
    case file:read_file(Path) of
        {ok, Content} ->
            case unicode:characters_to_binary(Content) of
                Utf8 when is_binary(Utf8) -> {ok, Utf8};
                _ -> {error, {unreadable, <<"invalid UTF-8">>}}
            end;
        {error, enoent} -> {error, not_found};
        {error, eisdir} -> {error, {unreadable, <<"is a directory">>}};
        {error, eacces} -> {error, {unreadable, <<"permission denied">>}};
        {error, Reason} -> {error, {unreadable, unicode:characters_to_binary(file:format_error(Reason))}}
    end.

rescue(Fn) ->
    try
        {ok, Fn()}
    catch
        Class:Reason:Stacktrace ->
            Msg = io_lib:format("~p:~p at ~p", [Class, Reason, Stacktrace]),
            {error, list_to_binary(lists:flatten(Msg))}
    end.
