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

all_env() ->
    Env = os:getenv(),
    lists:foldl(
        fun(Entry, Acc) ->
            case string:split(Entry, "=", leading) of
                [Key, Value] ->
                    maps:put(unicode:characters_to_binary(Key), unicode:characters_to_binary(Value), Acc);
                [Key] ->
                    maps:put(unicode:characters_to_binary(Key), <<>>, Acc);
                _ ->
                    Acc
            end
        end,
        #{},
        Env
    ).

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
