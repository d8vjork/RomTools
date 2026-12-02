#include "RomToolsParser.h"

#include "librpfile/config.librpfile.h"
#include "libromdata/RomDataFactory.hpp"
#include "librpbase/RomData.hpp"
#include "librpbase/TextOut.hpp"
#include "librpbase/img/RpPng.hpp"
#include "librpfile/RpFile.hpp"
#include "librpfile/VectorFile.hpp"
#include "librpfile/compression/TransparentDecompressionFactory.hpp"
#include "librptexture/img/rp_image.hpp"

#include <memory>
#include <sstream>
#include <string>
#include <vector>

struct RTPInspection {
    std::string json;
    std::vector<uint8_t> icon;
};

namespace {
constexpr size_t outputLimit = 4 * 1024 * 1024;
constexpr int iconDimensionLimit = 512;

std::vector<uint8_t> loadIcon(const LibRpBase::RomData &rom) {
    if (!(rom.supportedImageTypes() & LibRpBase::RomData::IMGBF_INT_ICON)) {
        return {};
    }
    const auto icon = rom.image(LibRpBase::RomData::IMG_INT_ICON);
    if (!icon || !icon->isValid() || icon->width() > iconDimensionLimit || icon->height() > iconDimensionLimit) {
        return {};
    }
    auto encoded = std::make_shared<LibRpFile::VectorFile>();
    if (LibRpBase::RpPng::save(encoded, icon) != 0 || encoded->vector().size() > outputLimit) {
        return {};
    }
    return std::move(encoded->vector());
}
}

RTPStatus rtp_inspect(const char *path, bool metadata, RTPInspection **result) {
    *result = nullptr;
    try {
        LibRpFile::IRpFilePtr file = std::make_shared<LibRpFile::RpFile>(path, LibRpFile::RpFile::FM_OPEN_READ);
        if (!file->isOpen()) {
            return RTP_STATUS_UNREADABLE;
        }
        if (auto expanded = LibRpFile::TransparentDecompressionFactory::create(file)) {
            file = std::move(expanded);
        }
        const auto rom = LibRomData::RomDataFactory::create(file);
        if (!rom || !rom->isValid()) {
            return RTP_STATUS_UNSUPPORTED;
        }
        auto inspection = std::make_unique<RTPInspection>();
        if (metadata) {
            std::ostringstream json;
            // Match rpcli's array format so exports share the same schema.
            json << '[' << LibRpBase::JSONROMOutput(rom.get()) << "]\n";
            if (!json || json.tellp() > static_cast<std::streamoff>(outputLimit)) {
                return RTP_STATUS_OUTPUT_LIMIT;
            }
            inspection->json = std::move(json).str();
        }
        inspection->icon = loadIcon(*rom);
        *result = inspection.release();
        return RTP_STATUS_OK;
    } catch (...) {
        return RTP_STATUS_FAILED;
    }
}

const uint8_t *rtp_metadata_json(const RTPInspection *inspection, size_t *size) {
    *size = inspection->json.size();
    return reinterpret_cast<const uint8_t *>(inspection->json.data());
}

const uint8_t *rtp_icon_png(const RTPInspection *inspection, size_t *size) {
    *size = inspection->icon.size();
    return inspection->icon.data();
}

void rtp_release(RTPInspection *inspection) {
    delete inspection;
}
