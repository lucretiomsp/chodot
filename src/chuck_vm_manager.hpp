#pragma once

#include <any>
#include <unordered_map>
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/audio_stream_player.hpp>
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <chuck.h>
#include <chuck_globals.h>

using namespace godot;

class ChuckVMManager : public Node
{
	GDCLASS(ChuckVMManager, Node);

public:
	struct GlobalVariableContainer
	{
		enum class Type
		{
			Int,
			Float,
			String
		};
		Type type;
		std::string name;
		std::any value;
	};

private:
	// our ChucK instance
	ChucK * the_chuck = NULL;
	// audio input buffer
	SAMPLE * g_inputBuffer = NULL;
	// audio output buffer
	SAMPLE * g_outputBuffer = NULL;
	// our audio buffer size
	t_CKINT g_bufferSize = 0;

	// ChucK output is rendered with MAX_OUTPUT_PLAYERS stereo pairs. Player i is fed
	// channels (2i, 2i+1), so a shred can target it with e.g. `=> dac.chan(2)`.
	static constexpr int MAX_OUTPUT_PLAYERS = 8;
	// Output players, by ObjectID so a freed node is detected instead of dereferenced.
	std::vector<ObjectID> audio_stream_player_ids;
	// Peak sample of the last block pushed to each player, for meters and tests.
	std::vector<float> output_peaks;

	void process_audio();
	AudioStreamPlayer* get_player_at(size_t index) const;

	static std::unordered_map<std::string, ChuckVMManager*> instance_map;
	std::vector<std::string> registered_events;

	std::vector<GlobalVariableContainer> registered_global_variables;

	// shred id
    t_CKUINT shredID = 0;
    // our shred ID stack
    vector<t_CKUINT> shredIDs;

	// global event array
	vector<string> global_events;

	static void all_globals_cb_static(const vector<Chuck_Globals_TypeValue> &list, void *data);
	void all_globals_cb( const vector<Chuck_Globals_TypeValue> & list);

	// TODO: event_broadcast()
	// It should listen for all events, and then send a signal
	// Signal should have name of the event, and args if possible
	static void event_listener_cb_static(const char* name);
	void event_listener_cb(const char* name);

	// allocate global audio buffers
	void alloc_global_buffers( t_CKINT bufferSize );
	// de-allocate global audio buffers
	void cleanup_global_buffers();

protected:
	static void _bind_methods();

public:
	ChuckVMManager();
	~ChuckVMManager();

	void _ready() override;
	void _process(double delta) override;

	godot::String hello_node();

	// Shred Manipulation
	// Both return false (and add no shred) if the ChucK code fails to compile.
	bool run_code(godot::String code);
	bool add_shred(godot::String content);
	void remove_last_shred();
	void remove_shred(int _shredID);
	void remove_all_shreds();
	godot::PackedInt32Array get_shred_ids();

	// Globals
	void register_global_events();
	void broadcast_global_event(String name);
	void signal_global_event(String name);
	void set_global_string(const String& name, const String& value);
	void set_global_float(const String& name, double value);
	void set_global_int(const String& name, int value);
	void register_global_float(const String& name);
	void register_global_int(const String& name);
	void register_global_string(const String& name);
	GlobalVariableContainer* find_registered_global_variable(const std::string& name);
	t_CKFLOAT get_global_float(const String& name);
	int64_t get_global_int(const String& name);
	String get_global_string(const String& name);

	// Setters and Getters
	// Single-player convenience: the player at index 0.
	void set_audio_stream_player(AudioStreamPlayer* p_audio_stream_player);
	AudioStreamPlayer* get_audio_stream_player() const;
	// All output players; player i receives ChucK channels 2i and 2i+1.
	void set_audio_stream_players(const TypedArray<AudioStreamPlayer>& players);
	TypedArray<AudioStreamPlayer> get_audio_stream_players() const;
	// Peak sample (0..1+) of the last block sent to player `index`; 0 if none.
	double get_output_peak(int index) const;
};
