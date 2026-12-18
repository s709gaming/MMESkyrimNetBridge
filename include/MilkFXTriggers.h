#pragma once
#include <array>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <optional>
#include <stdexcept>
#include <string>
#include <algorithm>
#include <cctype>
#include <charconv>
#include <cmath>

// Milk FX reloads its Documents override. Keep the base INI read-only and never
// serialize unrelated settings from our copy of the defaults.
namespace MME::MilkFX {
namespace fs = std::filesystem;
using Text = std::string;
constexpr std::array<const char*, 6> keys{"Climax","Spank","BreastPlay","Enabled","SkipPlayer","SexLab"};

inline Text token(Text value) {
    const auto start = value.find_first_not_of(" \t\r");
    if (start == Text::npos) return {};
    value = value.substr(start, value.find_last_not_of(" \t\r") - start + 1);
    std::transform(value.begin(), value.end(), value.begin(), [](unsigned char c){return static_cast<char>(std::tolower(c));});
    return value;
}

inline Text read(const fs::path& file) {
    if (fs::file_size(file) > 131072) throw std::runtime_error("oversize");
    std::ifstream f(file, std::ios::binary);
    Text data{std::istreambuf_iterator<char>(f),{}};
    if (!f || data.size()!=fs::file_size(file) || data.find('\0')!=Text::npos)
        throw std::runtime_error("unreadable");
    return data;
}

struct Ini {
    Text text;
    std::optional<float> leakSeconds;
    std::array<std::optional<bool>,keys.size()> values{};
    std::array<size_t,keys.size()> positions{}, sizes{};
    size_t triggerStart = Text::npos;
    size_t generalStart = Text::npos;

    explicit Ini(Text input):text(std::move(input)) {
        Text section;
        for (size_t pos=text.starts_with("\xEF\xBB\xBF") ? 3u : 0u; pos<text.size();) {
            const auto end=text.find('\n',pos);
            const auto start=pos;
            auto line=text.substr(pos,end-pos);
            pos=end==Text::npos ? text.size() : end+1;
            line=line.substr(0,line.find_first_of(";#"));
            auto clean=token(line);
            if (clean.empty()) continue;
            if (clean.front()=='[') {
                if (clean.back()!=']') throw std::runtime_error("bad section");
                section=token(clean.substr(1,clean.size()-2));
                if (section=="triggers" || section=="general") {
                    auto& insertAt = section=="triggers" ? triggerStart : generalStart;
                    if (insertAt!=Text::npos) throw std::runtime_error("duplicate section");
                    insertAt=pos;
                }
                continue;
            }
            auto eq=line.find('=');
            if (eq==Text::npos) continue;
            if (section=="leak" && token(line.substr(0,eq))=="seconds") {
                const auto v=token(line.substr(eq+1));
                float seconds=0;
                const auto endValue=v.data()+v.size();
                auto result=std::from_chars(v.data(),endValue,seconds);
                if (result.ec==std::errc{} && result.ptr==endValue && seconds>0 && seconds<=86400)
                    leakSeconds=seconds;
                continue;
            }
            for (size_t i=0;i<keys.size();++i) {
                if (section!=(i<3 ? "triggers":"general") || token(line.substr(0,eq))!=token(keys[i])) continue;
                auto v=token(line.substr(eq+1));
                if (values[i].has_value() || (v!="true" && v!="false" && v!="1" && v!="0"))
                    throw std::runtime_error("ambiguous flag");
                values[i]=(v=="true" || v=="1");
                positions[i]=start+line.find_first_not_of(" \t",eq+1);
                sizes[i]=v.size();
            }
        }
    }

    Text changed(size_t index, bool enabled) const {
        if (index>=3 && index!=5) throw std::runtime_error("unknown trigger");
        const auto insertAt = index==5 ? generalStart : triggerStart;
        Text out=text, flag=enabled ? "true":"false";
        if (values[index].has_value()) return out.replace(positions[index], sizes[index], flag);
        const Text nl=text.find("\r\n")==Text::npos ? "\n":"\r\n";
        Text addition=Text(keys[index])+" = "+flag+nl;
        if (insertAt!=Text::npos && insertAt<text.size()) return out.insert(insertAt,addition);
        if (!out.empty() && out.back()!='\n') out+=nl;
        if (insertAt==Text::npos) out+=(index==5 ? "[General]" : "[Triggers]")+nl;
        return out+addition;
    }
};

inline int flags(const Ini& base,const Ini& user) {
    int bits=0;
    for (size_t i=0;i<keys.size();++i) {
        if (!base.values[i] && !user.values[i]) throw std::runtime_error("missing flag");
        if (user.values[i].value_or(base.values[i].value_or(false))) bits|=1<<i;
    }
    return bits;
}

// Index -1 reads flags. Index -2 reads the light leak guard in seconds. Only the three Triggers flags and General.SexLab are writable.
inline int access(const fs::path& basePath,const fs::path& path,int index,int state) noexcept {
    static std::mutex lock;
    const std::lock_guard guard(lock);
    try {
        if (index < -2 || (index>2 && index!=5) || (index<0 ? state!=-1 : state!=0 && state!=1)) return -2;
        const Ini base(read(basePath));
        const bool present=fs::exists(path);
        const Ini user(present ? read(path) : Text{});
        if (index==-2) {
            // The last particle can finish a fraction of a second after emission ends.
            const auto seconds=user.leakSeconds.value_or(base.leakSeconds.value_or(5.0f));
            return std::max(6,static_cast<int>(std::ceil(seconds))+1);
        }
        const int current=flags(base,user);
        if (index==-1 || ((current>>index)&1)==state) return current;
        if (fs::is_symlink(path)) return -2;
        const auto next=user.changed(index,state==1);
        if (flags(base,Ini(next))!=(current^(1<<index))) return -2;
        auto tmp=path;
        tmp+=".mme.tmp";
        std::ofstream out(tmp,std::ios::binary|std::ios::noreplace);
        if (!out) return -2;
        try {
            out.write(next.data(),static_cast<std::streamsize>(next.size()));
            out.close();
            if (!out || read(tmp)!=next || fs::exists(path)!=present || (present && read(path)!=user.text))
                throw std::runtime_error("file changed");
            fs::rename(tmp,path);
        } catch (...) {
            std::error_code ignored;
            fs::remove(tmp,ignored);
            throw;
        }
        return flags(base,Ini(read(path)));
    } catch (...) { return -2; }
}
} // namespace MME::MilkFX
