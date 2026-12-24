#include "modules/portal/pipewire_stubs.h"

#include <dlfcn.h>
#include <pipewire/pipewire.h>

namespace {

@POINTERS@
template <typename Function>
bool load(void *library, const char *name, Function &pointer) {
    pointer = reinterpret_cast<Function>(dlsym(library, name));
    return pointer != nullptr;
}

}

extern "C" {

@FUNCTIONS@
}

namespace modules_portal {

bool InitializeStubs(const StubPathMap &paths) {
    auto entry = paths.find(kModulePipewire);
    if (entry == paths.end()) {
        return false;
    }
    for (const auto &path : entry->second) {
        if (void *library = dlopen(path.c_str(), RTLD_LAZY)) {
            if (@LOADS@) {
                return true;
            }
            dlclose(library);
        }
    }
    return false;
}

}
