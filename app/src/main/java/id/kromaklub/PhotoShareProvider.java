package id.kromaklub;

import androidx.core.content.FileProvider;

/** Keeps photo sharing separate from the provider registered by the embedded engine. */
public final class PhotoShareProvider extends FileProvider { }
